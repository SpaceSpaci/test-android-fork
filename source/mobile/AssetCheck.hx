package mobile;

import lime.app.Application;
import sys.FileSystem;

class AssetCheck
{
	public static function run():Void
{
    if (found()) return;

    Application.current.window.alert(
        "Please upload mods or assets to continue.\n\nPut them in:\n" + Sys.getCwd() + "\n\nThen press OK.",
        "Missing files");

    if (found()) return;

    var p = "assets/shared/images";

    var info = "Files still not found.\n\n"
        + "assets: " + FileSystem.exists("assets")
        + "\nassets/shared: " + FileSystem.exists("assets/shared")
        + "\nimages: " + FileSystem.exists(p)
        + "\nalphabet.png: " + found()
        + "\n\nFolder: " + Sys.getCwd();

    Application.current.window.alert(info, "Closing");

    Sys.exit(0);
}
	
	static function found():Bool
		return FileSystem.exists("assets/shared/images/alphabet.png");
}
