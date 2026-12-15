import com.jpexs.decompiler.flash.SWF;
import com.jpexs.decompiler.flash.abc.ABC;
import com.jpexs.decompiler.flash.abc.ScriptPack;
import com.jpexs.decompiler.flash.abc.avm2.AVM2ConstantPool;
import com.jpexs.decompiler.flash.abc.types.ABCException;
import com.jpexs.decompiler.flash.abc.types.ClassInfo;
import com.jpexs.decompiler.flash.abc.types.InstanceInfo;
import com.jpexs.decompiler.flash.abc.types.MethodBody;
import com.jpexs.decompiler.flash.abc.types.MethodInfo;
import com.jpexs.decompiler.flash.abc.types.Multiname;
import com.jpexs.decompiler.flash.abc.types.Namespace;
import com.jpexs.decompiler.flash.abc.types.ScriptInfo;
import com.jpexs.decompiler.flash.abc.types.traits.Trait;
import com.jpexs.decompiler.flash.abc.types.traits.TraitClass;
import com.jpexs.decompiler.flash.abc.types.traits.Traits;
import com.jpexs.decompiler.flash.importers.As3ScriptReplacerFactory;
import com.jpexs.decompiler.flash.importers.As3ScriptReplacerInterface;
import com.jpexs.decompiler.flash.tags.ABCContainerTag;
import com.jpexs.decompiler.flash.tags.Tag;
import com.jpexs.decompiler.graph.DottedChain;
import java.io.BufferedReader;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.FileReader;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;

/**
 * Adds or repairs AS3 SymbolClass-backed classes using FFDec library APIs.
 *
 * Single: AddSelectClass &lt;in.swf&gt; &lt;out.swf&gt; &lt;donorLink&gt; &lt;newLink&gt; &lt;newId&gt; [idProp]
 * Batch:  AddSelectClass &lt;in.swf&gt; &lt;out.swf&gt; --batch &lt;jobs.txt&gt;
 *   jobs.txt lines: donorLink&lt;TAB&gt;newLink&lt;TAB&gt;newId&lt;TAB&gt;idProp
 *   idProp empty or '-' = stub class with no id field.
 *
 * Never share MethodInfo/MethodBody indexes with the donor — that corrupts the donor.
 */
public class AddSelectClass {
    public static void main(String[] args) throws Exception {
        if (args.length < 3) {
            usage();
            System.exit(2);
        }
        String infile = args[0];
        String outfile = args[1];

        List<Job> jobs = new ArrayList<>();
        if (args.length >= 4 && "--batch".equals(args[2])) {
            if (args.length < 4) {
                usage();
                System.exit(2);
            }
            try (BufferedReader br = new BufferedReader(new FileReader(args[3]))) {
                String line;
                while ((line = br.readLine()) != null) {
                    line = line.trim();
                    if (line.isEmpty() || line.startsWith("#")) continue;
                    String[] p = line.split("\t");
                    if (p.length < 3) {
                        throw new RuntimeException("Bad batch line (need donor\\tnew\\tid[\\tidProp]): " + line);
                    }
                    String idProp = p.length >= 4 && p[3] != null ? p[3].trim() : "characterID";
                    jobs.add(new Job(p[0].trim(), p[1].trim(), p[2].trim(), normalizeIdProp(idProp)));
                }
            }
        } else {
            if (args.length < 5) {
                usage();
                System.exit(2);
            }
            String idProp = args.length >= 6 && args[5] != null ? args[5].trim() : "characterID";
            jobs.add(new Job(args[2], args[3], args[4], normalizeIdProp(idProp)));
        }

        if (jobs.isEmpty()) throw new RuntimeException("No AddSelectClass jobs.");

        try (FileInputStream fis = new FileInputStream(infile)) {
            SWF swf = new SWF(fis, true);
            ABC abc = null;
            for (Tag t : swf.getTags()) {
                if (t instanceof ABCContainerTag) {
                    abc = ((ABCContainerTag) t).getABC();
                    if (abc != null) break;
                }
            }
            if (abc == null) throw new RuntimeException("No ABC tag");

            As3ScriptReplacerInterface replacer = As3ScriptReplacerFactory.createFFDec();
            List<SWF> deps = new ArrayList<>();
            deps.add(swf);

            int n = 0;
            for (Job job : jobs) {
                n++;
                int donorClassIdx = abc.findClassByName(job.donor);
                if (donorClassIdx < 0) throw new RuntimeException("Donor class missing: " + job.donor);

                InstanceInfo donorInst = abc.instance_info.get(donorClassIdx);
                int donorIinit = donorInst.iinit_index;
                int donorCinit = abc.class_info.get(donorClassIdx).cinit_index;
                byte[] donorIinitBefore = copyBodyBytes(abc, donorIinit);
                byte[] donorCinitBefore = copyBodyBytes(abc, donorCinit);

                SuperInfo superInfo = resolveSuper(abc, donorInst);

                ScriptPack newPack = findPack(swf, job.neu);
                if (newPack == null) {
                    System.out.println("[" + n + "/" + jobs.size() + "] Creating shell " + job.neu);
                    ensureClassShell(abc, donorClassIdx, job.neu);
                    swf.clearScriptCache();
                    swf.clearAbcListCache();
                    abc.clearPacksCache();
                    newPack = findPack(swf, job.neu);
                    if (newPack == null) {
                        throw new RuntimeException("Failed to create script pack for " + job.neu);
                    }
                } else {
                    System.out.println("[" + n + "/" + jobs.size() + "] Replacing " + job.neu);
                }

                // Donor index can shift after shell insert — re-resolve.
                donorClassIdx = abc.findClassByName(job.donor);
                if (donorClassIdx < 0) throw new RuntimeException("Donor class disappeared: " + job.donor);

                String as = buildSource(job.neu, job.newId, job.idProp, superInfo);
                abc.replaceScriptPack(replacer, newPack, as, deps);

                donorClassIdx = abc.findClassByName(job.donor);
                if (donorClassIdx < 0)
                    throw new RuntimeException("Donor class missing after replace: " + job.donor);
                InstanceInfo donorAfter = abc.instance_info.get(donorClassIdx);
                if (donorAfter.iinit_index != donorIinit)
                    throw new RuntimeException("Donor iinit_index changed — aborting at " + job.neu);
                if (!Arrays.equals(donorIinitBefore, copyBodyBytes(abc, donorIinit)))
                    throw new RuntimeException("Donor " + job.donor + " iinit bytecode changed — aborting at " + job.neu);
                if (!Arrays.equals(donorCinitBefore, copyBodyBytes(abc, donorCinit)))
                    throw new RuntimeException("Donor " + job.donor + " cinit bytecode changed — aborting at " + job.neu);
            }

            try { abc.pack(); } catch (Throwable packEx) {
                System.out.println("abc.pack() skipped: " + packEx.getMessage());
            }

            try (FileOutputStream fos = new FileOutputStream(outfile)) {
                swf.saveTo(fos);
            }
            System.out.println("OK wrote " + outfile + " (" + jobs.size() + " class(es))");
        }
    }

    static void usage() {
        System.err.println("Usage: AddSelectClass <in.swf> <out.swf> <donorLink> <newLink> <newId> [idProp]");
        System.err.println("   or: AddSelectClass <in.swf> <out.swf> --batch <jobs.txt>");
        System.err.println("  jobs.txt lines: donorLink\\tnewLink\\tnewId[\\tidProp]");
        System.err.println("  idProp empty or '-' = stub class with no id field (stock/classic/congrats).");
    }

    static String normalizeIdProp(String idProp) {
        if (idProp == null) return "characterID";
        idProp = idProp.trim();
        if ("-".equals(idProp) || "none".equalsIgnoreCase(idProp) || "stub".equalsIgnoreCase(idProp))
            return "";
        return idProp;
    }

    static final class Job {
        final String donor;
        final String neu;
        final String newId;
        final String idProp;

        Job(String donor, String neu, String newId, String idProp) {
            this.donor = donor;
            this.neu = neu;
            this.newId = newId;
            this.idProp = idProp;
        }
    }

    static final class SuperInfo {
        final String simpleName;
        final String importType;
        final boolean bitmapData;

        SuperInfo(String simpleName, String importType, boolean bitmapData) {
            this.simpleName = simpleName;
            this.importType = importType;
            this.bitmapData = bitmapData;
        }
    }

    static SuperInfo resolveSuper(ABC abc, InstanceInfo di) {
        try {
            if (di.super_index > 0) {
                Multiname sm = abc.constants.getMultiname(di.super_index);
                DottedChain dc = sm.getNameWithNamespace(new HashSet<String>(), abc, abc.constants, true);
                String last = dc.getLast();
                if (last != null && !last.isEmpty()) {
                    boolean isBd = "BitmapData".equals(last);
                    String imp = isBd ? "flash.display.BitmapData" : "flash.display." + last;
                    if ("Object".equals(last)) {
                        return new SuperInfo("MovieClip", "flash.display.MovieClip", false);
                    }
                    return new SuperInfo(last, imp, isBd);
                }
            }
        } catch (Throwable t) {
            System.out.println("super resolve fallback: " + t.getMessage());
        }
        return new SuperInfo("MovieClip", "flash.display.MovieClip", false);
    }

    static String buildSource(String neu, String newId, String idProp, SuperInfo sup) {
        if (sup.bitmapData) {
            return "package\n{\n"
                + "   import flash.display.BitmapData;\n\n"
                + "   public dynamic class " + neu + " extends BitmapData\n"
                + "   {\n"
                + "      public function " + neu + "(param1:int = 640, param2:int = 360)\n"
                + "      {\n"
                + "         super(param1,param2);\n"
                + "      }\n"
                + "   }\n"
                + "}\n";
        }

        if (idProp == null || idProp.isEmpty()) {
            // PA charselect intros are multi-frame; without stop() they loop forever.
            boolean charselect = neu != null && neu.toLowerCase().endsWith("_charselect");
            if (charselect) {
                return "package\n{\n"
                    + "   import " + sup.importType + ";\n\n"
                    + "   public dynamic class " + neu + " extends " + sup.simpleName + "\n"
                    + "   {\n"
                    + "      public function " + neu + "()\n"
                    + "      {\n"
                    + "         super();\n"
                    + "         var last:int = this.totalFrames > 0 ? this.totalFrames - 1 : 0;\n"
                    + "         addFrameScript(last,this.ssf2mmStopFrame);\n"
                    + "      }\n\n"
                    + "      internal function ssf2mmStopFrame() : *\n"
                    + "      {\n"
                    + "         stop();\n"
                    + "      }\n"
                    + "   }\n"
                    + "}\n";
            }
            return "package\n{\n"
                + "   import " + sup.importType + ";\n\n"
                + "   public dynamic class " + neu + " extends " + sup.simpleName + "\n"
                + "   {\n"
                + "      public function " + neu + "()\n"
                + "      {\n"
                + "         super();\n"
                + "      }\n"
                + "   }\n"
                + "}\n";
        }

        return "package\n{\n"
            + "   import " + sup.importType + ";\n\n"
            + "   public dynamic class " + neu + " extends " + sup.simpleName + "\n"
            + "   {\n"
            + "      public var " + idProp + ":String;\n\n"
            + "      public function " + neu + "()\n"
            + "      {\n"
            + "         super();\n"
            + "         addFrameScript(0,this.frame1);\n"
            + "      }\n\n"
            + "      internal function frame1() : *\n"
            + "      {\n"
            + "         this." + idProp + " = \"" + newId + "\";\n"
            + "      }\n"
            + "   }\n"
            + "}\n";
    }

    static byte[] copyBodyBytes(ABC abc, int methodInfoIndex) {
        MethodBody body = abc.findBody(methodInfoIndex);
        if (body == null) return new byte[0];
        byte[] code = body.getCodeBytes();
        return code == null ? new byte[0] : Arrays.copyOf(code, code.length);
    }

    static ScriptPack findPack(SWF swf, String name) throws Exception {
        for (ScriptPack p : swf.getAS3Packs()) {
            if (name.equals(p.getPathScriptName())) return p;
        }
        return null;
    }

    static void ensureClassShell(ABC abc, int donorClassIdx, String newName) throws Exception {
        AVM2ConstantPool c = abc.constants;
        int qnameIdx = c.getQnameId(newName, Namespace.KIND_PACKAGE, "", true);
        InstanceInfo di = abc.instance_info.get(donorClassIdx);

        InstanceInfo ni = new InstanceInfo();
        ni.name_index = qnameIdx;
        ni.super_index = di.super_index;
        ni.flags = di.flags;
        ni.protectedNS = di.protectedNS;
        ni.interfaces = di.interfaces != null
            ? java.util.Arrays.copyOf(di.interfaces, di.interfaces.length)
            : new int[0];
        ni.iinit_index = addStubMethod(abc, true);
        ni.instance_traits = new Traits();

        ClassInfo nc = new ClassInfo();
        nc.cinit_index = addStubMethod(abc, false);
        nc.static_traits = new Traits();

        int insertAt = abc.instance_info.size();
        abc.addClass(nc, ni, insertAt);

        TraitClass tc = new TraitClass();
        tc.name_index = qnameIdx;
        tc.class_info = insertAt;
        tc.kindType = Trait.TRAIT_CLASS;
        tc.kindFlags = 0;
        tc.slot_id = 1;

        Traits scriptTraits = new Traits();
        scriptTraits.addTrait(tc);
        ScriptInfo nsi = new ScriptInfo(scriptTraits);
        nsi.init_index = addStubMethod(abc, false);
        abc.script_info.add(nsi);
        System.out.println("Added class idx=" + insertAt + " qname=" + qnameIdx
            + " iinit=" + ni.iinit_index + " cinit=" + nc.cinit_index
            + " sinit=" + nsi.init_index);
    }

    static int addStubMethod(ABC abc, boolean instanceInit) throws Exception {
        MethodInfo mi = new MethodInfo();
        mi.param_types = new int[0];
        mi.ret_type = 0;
        mi.name_index = 0;
        mi.flags = 0;
        int miIdx = abc.addMethodInfo(mi);

        byte[] code;
        int maxStack;
        int maxRegs;
        int maxScope;
        if (instanceInit) {
            code = new byte[] {(byte) 0xD0, 0x30, 0x49, 0x00, 0x47};
            maxStack = 2;
            maxRegs = 1;
            maxScope = 1;
        } else {
            code = new byte[] {0x47};
            maxStack = 1;
            maxRegs = 1;
            maxScope = 1;
        }

        MethodBody body = new MethodBody(abc, new Traits(), code, new ABCException[0]);
        body.method_info = miIdx;
        body.max_stack = maxStack;
        body.max_regs = maxRegs;
        body.init_scope_depth = 0;
        body.max_scope_depth = maxScope;
        abc.addMethodBody(body);
        return miIdx;
    }
}
