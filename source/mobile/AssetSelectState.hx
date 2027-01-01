package mobile;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import states.TitleState;

class AssetSelectState extends FlxState
{
    public static var useExternalStorage:Bool = false;

    override public function create():Void
    {
        super.create();

        var title = new FlxText(
            0, 150, FlxG.width,
            "THREADRIPPER ENGINE",
            40
        );
        title.setFormat(null, 40, FlxColor.WHITE, CENTER);
        add(title);

        var subtitle = new FlxText(
            0, 230, FlxG.width,
            "Choose your asset source",
            24
        );
        subtitle.setFormat(null, 24, FlxColor.WHITE, CENTER);
        add(subtitle);

        var externalButton = new FlxButton(
            0, 340,
            "External Storage",
            selectExternalStorage
        );
        externalButton.screenCenter(X);
        add(externalButton);

        var builtInButton = new FlxButton(
            0, 390,
            "Built-in Data",
            selectBuiltInData
        );
        builtInButton.screenCenter(X);
        add(builtInButton);

        var description = new FlxText(
            0, 470, FlxG.width,
            "External Storage: Use downloaded game assets.\n"
            + "Built-in Data: Use assets packaged inside the APK.",
            18
        );
        description.setFormat(null, 18, FlxColor.WHITE, CENTER);
        add(description);
    }
    
function selectExternalStorage():Void
{
    AssetSystem.initializeExternalStorage();

    useExternalStorage = true;
    AssetSystem.externalStorage = true;

    FlxG.switchState(() -> new TitleState());
}

function selectBuiltInData():Void
{
    useExternalStorage = false;
    AssetSystem.externalStorage = false;

    FlxG.switchState(() -> new TitleState());
}
}
