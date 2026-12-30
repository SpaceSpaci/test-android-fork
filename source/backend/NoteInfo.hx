
package backend;

class NoteInfo
{
    // Mania indices:
    // 0 = 1K, 1 = 2K ... 8 = 9K
    public static inline var minMania:Int = 0;
    public static inline var maxMania:Int = 8;
    public static inline var defaultMania:Int = 3;

    public static var noteScales:Array<Float> = [
        0.775, 0.75, 0.725,
        0.7, 0.65, 0.6,
        0.55, 0.5, 0.45
    ];

    public static var arrowColors:Array<Array<String>> = [
        ["white"],
        ["purple", "red"],
        ["purple", "white", "red"],
        ["purple", "blue", "green", "red"],
        ["purple", "blue", "white", "green", "red"],
        ["purple", "green", "red", "yellow", "blue", "dark"],
        ["purple", "green", "red", "white", "yellow", "blue", "dark"],
        ["purple", "blue", "green", "red", "yellow", "violet", "black", "dark"],
        ["purple", "blue", "green", "red", "white", "yellow", "violet", "black", "dark"]
    ];

    public static var arrowDirColors:Array<Array<String>> = [
        ["left"],
        ["left", "right"],
        ["left", "white", "right"],
        ["left", "down", "up", "right"],
        ["left", "down", "white", "up", "right"],
        ["left", "up", "right", "yellow", "down", "dark"],
        ["left", "up", "right", "white", "yellow", "down", "dark"],
        ["left", "down", "up", "right", "yellow", "violet", "black", "dark"],
        ["left", "down", "up", "right", "white", "yellow", "violet", "black", "dark"]
    ];

    public static var strumDirs:Array<Array<String>> = [
        ["arrowSPACE"],
        ["arrowLEFT", "arrowRIGHT"],
        ["arrowLEFT", "arrowSPACE", "arrowRIGHT"],
        ["arrowLEFT", "arrowDOWN", "arrowUP", "arrowRIGHT"],
        ["arrowLEFT", "arrowDOWN", "arrowSPACE", "arrowUP", "arrowRIGHT"],
        ["arrowLEFT", "arrowUP", "arrowRIGHT", "arrowLEFT", "arrowDOWN", "arrowRIGHT"],
        ["arrowLEFT", "arrowUP", "arrowRIGHT", "arrowSPACE", "arrowLEFT", "arrowDOWN", "arrowRIGHT"],
        ["arrowLEFT", "arrowDOWN", "arrowUP", "arrowRIGHT", "arrowLEFT", "arrowDOWN", "arrowUP", "arrowRIGHT"],
        ["arrowLEFT", "arrowDOWN", "arrowUP", "arrowRIGHT", "arrowSPACE", "arrowLEFT", "arrowDOWN", "arrowUP", "arrowRIGHT"]
    ];

    public static var splashNums:Array<Array<Int>> = [
        [4],
        [0, 3],
        [0, 4, 3],
        [0, 1, 2, 3],
        [0, 1, 4, 2, 3],
        [0, 2, 3, 5, 1, 8],
        [0, 2, 3, 4, 5, 1, 8],
        [0, 1, 2, 3, 5, 6, 7, 8],
        [0, 1, 2, 3, 4, 5, 6, 7, 8]
    ];

    public static var radScales:Array<Float> = [
        0.775, 0.73, 0.725,
        0.7, 0.65, 0.58,
        0.53, 0.48, 0.43
    ];

    public static var swagWidth:Array<Int> = [];
    public static var coolWidth:Int = 160;

    // Keep mania inside the supported 1K-9K range.
    public static function normalizeMania(mania:Int):Int
    {
        if (mania < minMania)
            return minMania;

        if (mania > maxMania)
            return maxMania;

        return mania;
    }

    public static function getLaneCount(mania:Int):Int
    {
        return normalizeMania(mania) + 1;
    }

    public static function mapLane(
    lane:Int,
    sourceCount:Int,
    targetCount:Int
):Int
{
    if (sourceCount <= 1 || targetCount <= 1)
        return 0;

    var safeLane:Int = lane;

    if (safeLane < 0)
        safeLane = 0;

    if (safeLane >= sourceCount)
        safeLane = sourceCount - 1;

    return Std.int(Math.round(
        safeLane * (targetCount - 1) / (sourceCount - 1)
    ));
}

    // Get the note scale for a mania safely.
    public static function getNoteScale(mania:Int):Float
    {
        var safeMania:Int = normalizeMania(mania);

        if (noteScales == null || safeMania >= noteScales.length)
            return 0.7;

        return noteScales[safeMania];
    }

    // Get a lane's note colour safely.
    public static function getArrowColor(mania:Int, lane:Int):String
    {
        var safeMania:Int = normalizeMania(mania);

        if (arrowColors == null || safeMania >= arrowColors.length)
            return "purple";

        var colors:Array<String> = arrowColors[safeMania];

        if (colors == null || lane < 0 || lane >= colors.length)
            return "purple";

        return colors[lane];
    }

    // Get a lane's direction colour safely.
    public static function getArrowDirColor(mania:Int, lane:Int):String
    {
        var safeMania:Int = normalizeMania(mania);

        if (arrowDirColors == null || safeMania >= arrowDirColors.length)
            return "left";

        var colors:Array<String> = arrowDirColors[safeMania];

        if (colors == null || lane < 0 || lane >= colors.length)
            return "left";

        return colors[lane];
    }

    // Get a receptor direction safely.
    public static function getStrumDir(mania:Int, lane:Int):String
    {
        var safeMania:Int = normalizeMania(mania);

        if (strumDirs == null || safeMania >= strumDirs.length)
            return "arrowLEFT";

        var directions:Array<String> = strumDirs[safeMania];

        if (directions == null || lane < 0 || lane >= directions.length)
            return "arrowLEFT";

        return directions[lane];
    }

    // Get a splash animation index safely.
    public static function getSplashNum(mania:Int, lane:Int):Int
    {
        var safeMania:Int = normalizeMania(mania);

        if (splashNums == null || safeMania >= splashNums.length)
            return 0;

        var splashes:Array<Int> = splashNums[safeMania];

        if (splashes == null || lane < 0 || lane >= splashes.length)
            return 0;

        return splashes[lane];
    }

    // Recalculate receptor spacing values.
    public static function updateSwagWidth():Void
    {
        swagWidth = [];

        if (radScales == null)
            return;

        for (scale in radScales)
            swagWidth.push(Std.int(coolWidth * scale));
    }

    // Initialize NoteInfo data before gameplay uses it.
    public static function callAll():Void
    {
        updateSwagWidth();
    }

    // Safely retrieve the spacing value for a mania.
    public static function getSwagWidth(mania:Int):Int
    {
        var safeMania:Int = normalizeMania(mania);

        if (swagWidth == null || safeMania >= swagWidth.length)
            updateSwagWidth();

        if (swagWidth == null || safeMania >= swagWidth.length)
            return coolWidth;

        return swagWidth[safeMania];
    }
}
