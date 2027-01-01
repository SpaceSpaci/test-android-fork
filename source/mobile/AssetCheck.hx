package mobile;

import lime.app.Application;
import openfl.utils.Assets;
import haxe.Json;

class AssetCheck
{
    public static function run():Void
    {
        if (found()) return;

        Application.current.window.alert(
            "Base-game manifest could not be loaded.\n\n"
            + "Expected asset:\n"
            + "assets/base_game_manifest.json\n\n"
            + "Check Project.xml and the Android build.",
            "Manifest Error"
        );

        Sys.exit(0);
    }

    static function found():Bool
    {
        var path = "assets/base_game_manifest.json";

        if (!Assets.exists(path))
            return false;

        try
        {
            var manifest:Dynamic = Json.parse(Assets.getText(path));
            if (manifest == null)
                return false;

            var files:Array<Dynamic> = cast Reflect.field(manifest, "files");

            if (files == null || files.length == 0)
                return false;

            return true;
        }
        catch (e:Dynamic)
        {
            return false;
        }
    }
}
