package mobile;

import lime.app.Application;
import openfl.utils.Assets;

class AssetCheck
{
    public static function run():Void
    {
        if (found()) return;

        Application.current.window.alert(
            "Bundled game assets could not be found.\n\n"
            + "Expected asset:\n"
            + "assets/shared/images/alphabet.png\n\n"
            + "Check your Project.xml and Android build.",
            "Missing Game Assets"
        );

        Sys.exit(0);
    }

    static function found():Bool
    {
        return Assets.exists("assets/shared/images/alphabet.png");
    }
}
