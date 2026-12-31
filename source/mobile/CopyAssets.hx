package mobile;

import haxe.io.Path;
import lime.utils.Assets;
import sys.FileSystem;
import sys.io.File;

class CopyAssets
{
	public static function run():Void
	{
		var marker = "assets_copied.txt";
		if (FileSystem.exists(marker)) return;

		var failed = 0;
		for (id in Assets.list())
		{
			if (!StringTools.startsWith(id, "assets/")) continue;
			try {
				var dir = Path.directory(id);
				if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
				File.saveBytes(id, Assets.getBytes(id));
			} catch (e:Dynamic) {
				failed++;
				trace('copy failed: $id $e');
			}
		}
		if (failed == 0) File.saveContent(marker, "done");
	}
}
