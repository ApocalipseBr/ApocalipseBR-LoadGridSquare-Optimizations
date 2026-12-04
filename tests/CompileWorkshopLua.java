import java.nio.file.Files;
import java.nio.file.Path;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import zombie.core.Core;

class CompileWorkshopLua {
    public static void main(String[] args) throws Exception {
        Path mods = Path.of(args[0]);
        try (var paths = Files.walk(mods)) {
            var lua = paths.filter(Files::isRegularFile)
                .filter(path -> path.toString().endsWith(".lua"))
                .sorted()
                .toList();
            if (lua.isEmpty()) throw new IllegalArgumentException("No packaged Lua files in " + mods);
            for (boolean debug : new boolean[] { false, true }) {
                Core.debug = debug;
                for (Path file : lua) {
                    try (var reader = Files.newBufferedReader(file)) {
                        LuaCompiler.loadis(reader, file.toString(), J2SEPlatform.getInstance().newTable());
                    } catch (Exception error) {
                        throw new IllegalStateException("Cannot compile " + file + " with debug=" + debug, error);
                    }
                }
                System.out.println("Compiled " + lua.size() + " packaged Lua files with debug=" + debug);
            }
        }
    }
}
