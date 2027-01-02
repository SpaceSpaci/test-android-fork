package mobile;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import states.TitleState;

class AssetSelectState extends FlxState
{
    var status:FlxText;
    var busy:Bool = false;

    override public function create():Void
    {
        super.create();
        FlxG.mouse.visible = true;

        var title = new FlxText(0, 150, FlxG.width, "Choose your asset source");
        title.setFormat(null, 32, FlxColor.WHITE, CENTER);
        add(title);

        var external = new FlxButton(0, 300, "Download", function() choose(true));
        external.screenCenter(X);
        add(external);

        var builtIn = new FlxButton(0, 380, "Built-in Data", function() choose(false));
        builtIn.screenCenter(X);
        add(builtIn);

        status = new FlxText(0, 470, FlxG.width, "");
        status.setFormat(null, 18, FlxColor.WHITE, CENTER);
        add(status);
    }

    function choose(download:Bool):Void
    {
        if (busy) return;
        busy = true;

        try
        {
            AssetSystem.externalStorage = download;
            if (download)
            {
                var dir = "/storage/emulated/0/.threngine/";
                if (!sys.FileSystem.exists(dir)) sys.FileSystem.createDirectory(dir);
                Sys.setCwd(dir);
            }
            CopyAssets.run();

            if (!download)
            {
                done();
                return;
            }

            status.text = "Starting download...";
            AssetDownloader.start(
                function(now, total, path) status.text = '$now / $total\n$path',
                done,
                fail
            );
        }
        catch (e:Dynamic)
        {
            fail(Std.string(e));
        }
    }

    function done():Void
        FlxG.switchState(() -> new TitleState());

    function fail(message:String):Void
    {
        busy = false;
        status.text = message;
    }
}
