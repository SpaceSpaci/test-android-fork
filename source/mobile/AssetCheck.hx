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

		Application.current.window.alert(
			"Files still not found. The game will now close.",
			"Closing");
		Sys.exit(0);
	}

	static function found():Bool
		return FileSystem.exists("assets/shared/images/alphabet.png");
}
