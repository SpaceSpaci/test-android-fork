package notefield.play;

import notefield.cache.BinCache;
import notefield.cache.BinCache.BlockInfo;
import notefield.cache.BinCache.CacheEntry;
import notefield.cache.BinCache.CacheReader;
import notefield.cache.NoteCodec;
import notefield.play.NoteBlock.LaneData;

class NoteStore
{
	public static inline var OPP = 0;
	inline public static var PLAYER:Int = 1;

	static inline var KEEP_BEHIND_MS:Float = 3000;

	public var entry(default, null):CacheEntry;
	public var blocks(default, null):Array<NoteBlock> = [];
	public var keys(default, null):Int;
	public var laneCount(default, null):Int;
	public var mergeMs:Float;

	public var totals(default, null):Array<Float> = [0, 0];

	public var streaming(default, null):Bool = false;
	public var aheadMs:Float = 8000;

	public var songTime:Float = 0;

	public var chartNoteCount(default, null):Float = 0;
	public var chartNotesLoaded(default, null):Float = 0;
	public var cacheLoadSeconds(default, null):Float = 0;

	public var streamMadeUntil(default, null):Float = 0;

	public var streamFinished(default, null):Bool = false;
	public var streamError(default, null):String = null;

	var cache:BinCache;
	var stop:Bool = false;
	var threadDone:sys.thread.Lock = null;
	var wake:sys.thread.Lock = new sys.thread.Lock();

	public function new(cache:BinCache, entry:CacheEntry, mergeMs:Float)
	{
		this.cache = cache;
		this.entry = entry;
		this.mergeMs = mergeMs;
		keys = entry.keys;
		laneCount = keys * 2;
		var opp:Float = 0, pl:Float = 0;
		for (i in 0...entry.blocks.length) {
			var info:BlockInfo = entry.blocks[i];
			var b:NoteBlock = new NoteBlock(i, info.startUs / 1000, info.endUs / 1000);
			b.before = [opp, pl];
			opp += info.opp;
			pl += info.player;
			blocks.push(b);
		}
		totals = [opp, pl];
		chartNoteCount = opp + pl;
	}

	public inline function sideOf(lane:Int):Int
		return lane < keys ? OPP : PLAYER;

	public function loadAll(?onProgress:Float->Void):Void
	{
		var t0:Float = haxe.Timer.stamp();
		var r:CacheReader = cache.reader();
		try {
			for (b in blocks) {
				decodeInto(r, b);
				if(onProgress != null) onProgress((b.index + 1) / blocks.length);
			}
		} catch(e:Dynamic) {
			r.close();
			throw e;
		}
		r.close();
		cacheLoadSeconds = haxe.Timer.stamp() - t0;
		streamFinished = true;
		streamMadeUntil = Math.POSITIVE_INFINITY;
		countLoaded();
	}

	public function startStream(fromMs:Float, aheadMs:Float):Void
	{
		this.aheadMs = aheadMs;
		songTime = fromMs;
		var t0:Float = haxe.Timer.stamp();
		var r:CacheReader = cache.reader();
		try {
			for(b in blocks) if (b.endMs > fromMs - KEEP_BEHIND_MS && b.startMs < fromMs + Math.min(aheadMs, 3000)) decodeInto(r, b);
		} catch(e:Dynamic) {
			r.close();
			throw e;
		}
		r.close();
		cacheLoadSeconds = haxe.Timer.stamp() - t0;
		countLoaded();
		streaming = true;
		threadDone = new sys.thread.Lock();
		sys.thread.Thread.create(streamLoop);
	}

	function decodeInto(r:CacheReader, b:NoteBlock):Void
	{
		var info:BlockInfo = entry.blocks[b.index];
		NoteCodec.decode(r.readBlock(info), info.startUs, mergeMs, b);
	}

	function streamLoop():Void
	{
		var r:CacheReader = null;
		try {
			r = cache.reader();
			while (!stop) {
				var now:Float = songTime;
				var did:Bool = false;

				for (b in blocks) if(b.lanes != null && b.endMs < now - KEEP_BEHIND_MS) b.lanes = null;

				for (b in blocks) {
					if (b.startMs > now + aheadMs) break;
					if(b.endMs < now - KEEP_BEHIND_MS || b.lanes != null) continue;
					decodeInto(r, b);
					did = true;
					break;
				}
				updateMadeUntil(now);
				countLoaded();
				if(!did) wake.wait(0.05);
			}
		} catch(e:Dynamic) {
			streamError = Std.string(e);
			trace('stream json stopped: $e');
		}
		if(r != null) r.close();
		threadDone.release();
	}

	function updateMadeUntil(now:Float):Void
	{
		var until:Float = now;
		var all:Bool = true;
		for (b in blocks) {
			if (b.endMs <= now) continue;
			if(b.lanes == null) {
				all = false;
				break;
			}
			until = b.endMs;
		}
		streamMadeUntil = all ? Math.POSITIVE_INFINITY : until;
		streamFinished = all;
	}

	function countLoaded():Void
	{
		var n:Float = 0;
		for (b in blocks) if(b.lanes != null) n += b.drawn;
		chartNotesLoaded = n;
	}

	public function blockAt(t:Float):Int
	{
		var lo:Int = 0, hi:Int = blocks.length - 1, found:Int = 0;
		while (lo <= hi) {
			var mid:Int = (lo + hi) >> 1;
			if(blocks[mid].startMs <= t) {
				found = mid;
				lo = mid + 1;
			} else hi = mid - 1;
		}
		return found;
	}
	
public function passed(t:Float, side:Int):Float
{
    if (blocks == null || blocks.length == 0)
        return 0;

    if (side != OPP && side != PLAYER)
        return 0;

    var k:Int = blockAt(t);

    if (k < 0 || k >= blocks.length)
        return 0;

    var b:NoteBlock = blocks[k];

    if (b == null || b.before == null || side >= b.before.length)
        return 0;

    var base:Float = b.before[side];

    var sideCount:Float = side == OPP
        ? entry.blocks[k].opp
        : entry.blocks[k].player;

    if (t >= b.endMs)
        return base + sideCount;

    var lanes:Array<LaneData> = b.lanes;

    if (lanes == null)
    {
        var duration:Float = Math.max(1, b.endMs - b.startMs);
        var fraction:Float = Math.max(0, Math.min(1, (t - b.startMs) / duration));

        return base + fraction * sideCount;
    }

    var from:Int = side == OPP ? 0 : keys;
    var total:Float = base;

    for (l in from...(from + keys))
    {
        if (l < 0 || l >= lanes.length)
            continue;

        var lane:LaneData = lanes[l];

        if (lane == null)
            continue;

        total += lane.notesBefore(lane.lowerBound(t));
    }

    return total;
}

	public var lastLen(default, null):Float = 0;	

public function lastBefore(lane:Int, t:Float):Float
{
    lastLen = 0;

    if (blocks == null || blocks.length == 0)
        return Math.NEGATIVE_INFINITY;

    if (lane < 0 || lane >= laneCount)
        return Math.NEGATIVE_INFINITY;

    var k:Int = blockAt(t);

    while (k >= 0)
    {
        var block:NoteBlock = blocks[k];

        if (block == null)
            return Math.NEGATIVE_INFINITY;

        var lanes:Array<LaneData> = block.lanes;

        // An unloaded block has unknown note data.
        if (lanes == null)
            return Math.NEGATIVE_INFINITY;

        if (lane >= lanes.length)
            return Math.NEGATIVE_INFINITY;

        var l:LaneData = lanes[lane];

        if (l == null || l.times == null)
            return Math.NEGATIVE_INFINITY;

        var i:Int = l.lowerBound(t);

        if (i > l.times.length)
            i = l.times.length;

        if (i > 0)
        {
            var noteIndex:Int = i - 1;

            if (l.lens != null && noteIndex < l.lens.length)
                lastLen = l.lens[noteIndex];

            return l.times[noteIndex];
        }

        if (block.startMs < t - 10000)
            return Math.NEGATIVE_INFINITY;

        k--;
    }

    return Math.NEGATIVE_INFINITY;
}
	
public function dispose():Void
{
    if (streaming)
    {
        stop = true;
        wake.release();

        if (threadDone != null)
        {
            threadDone.wait();

            threadDone = null;
        }

        streaming = false;
    }

    for (b in blocks)
    {
        if (b != null)
            b.lanes = null;
    }

        chartNotesLoaded = 0;
}
}
