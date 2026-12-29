package backend;

class NoteInfo
{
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

    public static function updateSwagWidth():Void
    {
        swagWidth = [];

        for (scale in radScales)
            swagWidth.push(Std.int(coolWidth * scale));
    }

    public static function callAll():Void
    {
        updateSwagWidth();
    }

    public static function getLaneCount(mania:Int):Int
    {
        mania = Std.int(Math.max(minMania, Math.min(maxMania, mania)));
        return mania + 1;
    }
}
