package mobile;

import haxe.io.Path;
import openfl.utils.Assets;
import sys.FileSystem;
import sys.io.File;

class CopyAssets
{
	public static function run():Void
	{
		var marker = "assets_copied_v3.txt";
		if (FileSystem.exists(marker)) return;

		var failed = 0;
		for (id in lime.utils.Assets.list())
		{
			if (!StringTools.startsWith(id, "assets/")) continue;
			try {
				var dir = Path.directory(id);
				if (!FileSystem.exists(dir)) FileSystem.createDirectory(dir);
				var data = lime.utils.Assets.getBytes(id);
				if (data == null) { failed++; continue; }
				File.saveBytes(id, data);
			} catch (e:Dynamic) {
				failed++;
				trace('copy failed: $id $e');
			}
		}
		if (failed == 0) File.saveContent(marker, "done");
	}
}
