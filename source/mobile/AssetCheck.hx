package mobile;

import lime.app.Application;
import openfl.utils.Assets;

class AssetCheck
{
    public static function run():Void
    {
        if (found()) return;

        Application.current.window.alert(
            "Game assets could not be found.\n\n"
            + "Working directory:\n"
            + Sys.getCwd(),
            "Missing assets"
        );

        Sys.exit(0);
    }

    static function found():Bool
    {
        return Assets.exists("assets/shared/images/alphabet.png");
    }
}
