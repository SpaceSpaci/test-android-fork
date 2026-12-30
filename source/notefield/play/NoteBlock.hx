package notefield.play;

class LaneData
{
    public var n:Int = 0;

    public var times:Array<Float>;

    public var cum:Array<Float>;

    public var lens:Array<Float>;

    public function new() {}

    public inline function lowerBound(t:Float):Int
    {
        if (times == null || n <= 0)
            return 0;

        var count:Int = n;

        if (count > times.length)
            count = times.length;

        var lo:Int = 0;
        var hi:Int = count;

        while (lo < hi)
        {
            var mid:Int = (lo + hi) >>> 1;

            if (times[mid] < t)
                lo = mid + 1;
            else
                hi = mid;
        }

        return lo;
    }

    public inline function notesBefore(i:Int):Float
    {
        if (cum == null || cum.length == 0 || i <= 0)
            return 0;

        var index:Int = i - 1;

        if (index >= cum.length)
            index = cum.length - 1;

        return cum[index];
    }
}

class NoteBlock
{
    public var index:Int;

    public var startMs:Float;
    public var endMs:Float;

    public var lanes:Array<LaneData> = null;

    public var notes:Float = 0;

    public var drawn:Float = 0;

    public var before:Array<Float> = [0, 0];

    public function new(index:Int, startMs:Float, endMs:Float)
    {
        this.index = index;
        this.startMs = startMs;
        this.endMs = endMs;
    }

    public inline function loaded():Bool
    {
        return lanes != null;
    }
}
