package notefield.play;

import openfl.Vector;
import openfl.geom.ColorTransform;
import flixel.FlxBasic;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.tile.FlxDrawQuadsItem;
import flixel.math.FlxMatrix;
import flixel.math.FlxRect;
import notefield.play.NoteBlock.LaneData;

// flixel quads, raw openfl drawQuads gave us black squares lol
class NoteLayer extends FlxBasic
{
	inline static var MAX_QUADS = 400000;
	static inline var CONFIRM_FPS:Float = 24;

	public var store:NoteStore;
    public var skin:NoteSkin;
	
// Dynamic Mania mapping
    public var maniaKeys:Int = 4;
    public var sourceLaneMap:Array<Array<Int>> = [];

	public var downscroll:Bool = false;
	public var pxPerMs:Float = 0.45;

	public var skipPx:Float = 1;
	public var smooth:Bool = false;

	public var strumX:Array<Float> = [];
	public var strumY:Float = 50;

	public var farY:Float = 720;

	public var showNotes:Bool = true;
	public var drawHolds:Bool = true;
	public var showOpponent:Bool = true;
	public var lightOpp:Bool = true;
	public var lightPlayer:Bool = true;

	public var litMs:Float = 150;

	public var stepMs:Float = 150;
	public var splashPlayer:Bool = true;
	public var splashOpp:Bool = false;

	public var drawnNotes(default, null):Int = 0;
	public var skippedNotes(default, null):Float = 0;
	public var maxDrawn(default, null):Int = 0;
	public var maxSkipped(default, null):Float = 0;
	public var mergedNotes(default, null):Float = 0;
	public var maxMerged(default, null):Float = 0;

	var graphic:FlxGraphic;
	var frames:Array<FlxFrame> = [];
	var mtx:FlxMatrix = new FlxMatrix();
	var tint:Array<ColorTransform> = [new ColorTransform(), new ColorTransform()];
	var sideQuads:Array<Int> = [0, 0];

	var sideIndices:Array<Vector<Int>> = [new Vector<Int>(), new Vector<Int>()];
	var sideTransforms:Array<Vector<Float>> = [new Vector<Float>(), new Vector<Float>()];
	var indices:Vector<Int>;
	var transforms:Vector<Float>;
	var quads:Int = 0;

	var lastHit:Array<Float> = [];
    var lastLen:Array<Float> = [];

    var targetLastHit:Array<Float> = [];
    var targetLastLen:Array<Float> = [];

	// manual play, Playfield fills these
	public var manual:Bool = false;
	public var nearY:Float = 0;
	public var skipBefore:Float = Math.NEGATIVE_INFINITY;
	public var hitT:Array<Float> = [];
	public var hitLen:Array<Float> = [];
	public var splashT:Array<Float> = [];
	public var pressT:Array<Float> = [];
	public var pressed:Array<Bool> = [];
	public var hits:Array<Array<Float>> = [];

	public function new(store:NoteStore, skin:NoteSkin)
	{
		super();
		this.store = store;
		this.skin = skin;
		active = false;
		graphic = FlxGraphic.fromBitmapData(skin.atlas, false, null, false);
		graphic.persist = true;
		graphic.destroyOnNoUse = false;
		var r:Vector<Float> = skin.rects;
		for (i in 0...Std.int(r.length / 4)) {
			var f:FlxFrame = @:privateAccess new FlxFrame(graphic);
			f.frame = FlxRect.get(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
			frames.push(f);
		}
		for (l in 0...store.laneCount) {
			hitT.push(Math.NEGATIVE_INFINITY);
			hitLen.push(0);
			lastHit.push(Math.NEGATIVE_INFINITY);
            lastLen.push(0);
			splashT.push(Math.NEGATIVE_INFINITY);
			pressT.push(Math.NEGATIVE_INFINITY);
			pressed.push(false);
			hits.push([]);
		}
	}

	public function rebuildManiaMapping(newMania:Int):Void
{
    maniaKeys = backend.NoteInfo.getLaneCount(newMania);

    sourceLaneMap = [];

    for (i in 0...(maniaKeys * 2))
        sourceLaneMap.push([]);

    for (sourceLane in 0...store.laneCount)
    {
        var side:Int = sourceLane < store.keys
            ? NoteStore.OPP
            : NoteStore.PLAYER;

        var originalLane:Int = sourceLane % store.keys;

        var mappedLane:Int = backend.NoteInfo.mapLane(
            originalLane,
            store.keys,
            maniaKeys
        );

        sourceLaneMap[side * maniaKeys + mappedLane].push(sourceLane);
    }
	rebuildSkin(maniaKeys);
}

	function rebuildSkin(newKeys:Int):Void
{
    var splashes:Bool = skin != null && skin.splash.length > 0;

    for (f in frames)
        f.destroy();

    frames = [];

    if (graphic != null)
    {
        graphic.persist = false;
        graphic.destroy();
        graphic = null;
    }

    if (skin != null)
        skin.dispose();

    skin = new NoteSkin(newKeys, splashes);

    graphic = FlxGraphic.fromBitmapData(skin.atlas, false, null, false);
    graphic.persist = true;
    graphic.destroyOnNoUse = false;

    var r:Vector<Float> = skin.rects;

    for (i in 0...Std.int(r.length / 4))
    {
        var f:FlxFrame = @:privateAccess new FlxFrame(graphic);
        f.frame = FlxRect.get(
            r[i * 4],
            r[i * 4 + 1],
            r[i * 4 + 2],
            r[i * 4 + 3]
        );
        frames.push(f);
    }
}

	inline function mine(l:Int):Bool
		return manual && l >= store.keys;

	public function setOpponentAlpha(a:Float):Void
		tint[NoteStore.OPP].alphaMultiplier = a;

	inline function quad(id:Int, x:Float, y:Float, sx:Float, sy:Float):Void
	{
		if(id >= 0 && quads < MAX_QUADS) {
			indices[quads] = id;
			var o:Int = quads * 6;
			transforms[o] = sx;
			transforms[o + 1] = 0;
			transforms[o + 2] = 0;
			transforms[o + 3] = sy;
			transforms[o + 4] = x;
			transforms[o + 5] = y;
			quads++;
		}
	}

	inline function centred(id:Int, cx:Float, cy:Float):Void
	{
		if (id >= 0) quad(id, cx - skin.tileW[id] / 2, cy - skin.tileH[id] / 2, 1, 1);
	}

	public function render(songTime:Float):Void
{
    drawnNotes = 0;
    skippedNotes = 0;
    mergedNotes = 0;

    for (l in 0...store.laneCount)
    {
        if (mine(l))
        {
            lastHit[l] = hitT[l];
            lastLen[l] = hitLen[l];
        }
        else
        {
            lastHit[l] = store.lastBefore(l, songTime);
            lastLen[l] = store.lastLen;
        }
    }

    targetLastHit = [];
    targetLastLen = [];

    for (target in 0...(maniaKeys * 2))
    {
        var latest:Float = Math.NEGATIVE_INFINITY;
        var length:Float = 0;

        for (source in sourceLaneMap[target])
        {
            if (lastHit[source] > latest)
            {
                latest = lastHit[source];
                length = lastLen[source];
            }
        }

        targetLastHit.push(latest);
        targetLastLen.push(length);
    }

    for (side in 0...2)
    {
        quads = 0;
        indices = sideIndices[side];
        transforms = sideTransforms[side];

        if (side == NoteStore.PLAYER || showOpponent)
        {
            for (k in 0...maniaKeys)
            {
                var target:Int = side * maniaKeys + k;

                drawStrum(target, songTime);

                if (showNotes)
                {
                    for (source in sourceLaneMap[target])
                        drawLane(target, source, songTime);
                }

                if (side == NoteStore.PLAYER ? splashPlayer : splashOpp)
                {
                    for (source in sourceLaneMap[target])
                        drawSplash(source, target, songTime);
                }
            }
        }

        indices.length = quads;
        transforms.length = quads * 6;
        sideQuads[side] = quads;
    }

    if (drawnNotes > maxDrawn) maxDrawn = drawnNotes;
    if (skippedNotes > maxSkipped) maxSkipped = skippedNotes;
    if (mergedNotes > maxMerged) maxMerged = mergedNotes;
}

	inline function centreX(l:Int):Float
{
    var k:Int = l % maniaKeys;
    return strumX[l] + skin.tileW[skin.strum[k]] / 2;
}

inline function centreY(l:Int):Float
{
    return strumY + skin.tileH[skin.strum[l % maniaKeys]] / 2;
}
	
	function drawStrum(l:Int, t:Float):Void
{
    var k:Int = l % maniaKeys;
    var cx:Float = centreX(l);
    var cy:Float = centreY(l);
    var lit:Bool = l < maniaKeys ? lightOpp : lightPlayer;

    var frames:Array<Int> = skin.confirm[k];

    if (l >= maniaKeys)
    {
        var isPressed:Bool = false;
        var latestPress:Float = Math.NEGATIVE_INFINITY;

        for (source in sourceLaneMap[l])
        {
            if (pressed[source])
            {
                isPressed = true;
                if (pressT[source] > latestPress)
                    latestPress = pressT[source];
            }
        }

        if (isPressed)
        {
            var hit:Float = targetLastHit[l];

            if (hit >= latestPress && frames.length > 0)
            {
                confirm(frames, l, t, cx, cy);
                return;
            }

            var pf:Array<Int> = skin.press[k];

            if (pf.length > 0)
            {
                var f:Int = Std.int((t - latestPress) / 1000 * CONFIRM_FPS);
                if (f >= pf.length) f = pf.length - 1;
                if (f < 0) f = 0;

                centred(pf[f], cx, cy);
                return;
            }
        }

        centred(skin.strum[k], cx, cy);
        return;
    }

    var hit:Float = targetLastHit[l];
    var len:Float = targetLastLen[l];

    if (lit && frames.length > 0)
    {
        var holding:Bool = len > 0 && hit + len > t;

        if (holding || t - hit < litMs)
        {
            confirm(frames, l, t, cx, cy);
            return;
        }
    }

    centred(skin.strum[k], cx, cy);
}

	function confirm(frames:Array<Int>, l:Int, t:Float, cx:Float, cy:Float):Void
{
    var since:Float = t - targetLastHit[l];
    var holding:Bool = targetLastLen[l] > 0
        && targetLastHit[l] + targetLastLen[l] > t;

    var age:Float = holding && since > stepMs
        ? since % stepMs
        : since;

    var f:Int = Std.int(age / 1000 * CONFIRM_FPS);

    if (f >= frames.length) f = frames.length - 1;
    if (f < 0) f = 0;

    centred(frames[f], cx, cy);
}

	function drawSplash(source:Int, target:Int, t:Float):Void
{
    var k:Int = target % maniaKeys;

    if (k >= skin.splash.length) return;

    var hit:Float = mine(source)
        ? splashT[source]
        : lastHit[source];

    var since:Float = t - hit;

    if (since < 0 || since > 1000) return;

    var anims:Array<Array<Int>> = skin.splash[k];
    if (anims.length == 0) return;

    var h:Int = Std.int(Math.abs(hit * 7.31)) & 0xFFFF;
    var a:Int = h % anims.length;

    var fps:Float = skin.splashFps[0]
        + (h >> 4) % (skin.splashFps[1] - skin.splashFps[0] + 1);

    var f:Int = Std.int(since / 1000 * fps);
    var frames:Array<Int> = anims[a];

    if (f >= frames.length) return;

    var off:Array<Float> = skin.splashOff[k][a];

    quad(
        frames[f],
        strumX[target] + off[0],
        strumY + off[1],
        1,
        1
    );
}

	function drawLane(target:Int, source:Int, songTime:Float):Void
{
    var blocks:Array<NoteBlock> = store.blocks;
    if (blocks.length == 0) return;

    var k:Int = target % maniaKeys;
    var dir:Float = downscroll ? -1 : 1;

    var cx:Float = centreX(target);
    var sy:Float = centreY(target);

    var span:Float = Math.abs(farY - sy);
    var noteH:Float = skin.note[k] >= 0
        ? skin.tileH[skin.note[k]]
        : 0;

    var tEnd:Float = songTime + (span + noteH) / pxPerMs;
    var skipMs:Float = skipPx > 0 ? skipPx / pxPerMs : 0;

    var noteId:Int = skin.note[k];
    var holds:Bool = drawHolds && skin.holdPiece[k] >= 0;

    if (holds && lastLen[source] > 0
        && lastHit[source] + lastLen[source] > songTime)
    {
        hold(
            k, cx, sy, songTime,
            lastHit[source] + lastLen[source],
            tEnd, songTime, dir
        );
    }

    var own:Bool = mine(source);

    var from:Float = own
        ? Math.max(skipBefore, songTime - (Math.abs(sy - nearY) + noteH) / pxPerMs)
        : songTime;

    var hl:Array<Float> = hits[source];

    while (hl.length > 0 && hl[0] < from)
        hl.shift();

    var h:Int = 0;
    var lastDrawn:Float = Math.NEGATIVE_INFINITY;

    var b:Int = store.blockAt(from);

    while (b < blocks.length)
    {
        var block:NoteBlock = blocks[b];

        if (block.startMs >= tEnd) break;

        b++;

        var lanes:Array<LaneData> = block.lanes;
        if (lanes == null) continue;

        var lane:LaneData = lanes[source];
        if (lane == null) continue;

        var times:Array<Float> = lane.times;
        var lens:Array<Float> = holds ? lane.lens : null;

        var n:Int = lane.n;
        var i:Int = lane.lowerBound(from);
        var first:Int = i;

        while (i < n)
        {
            var t:Float = times[i];

            if (t >= tEnd) break;

            if (own && h < hl.length)
            {
                while (h < hl.length && hl[h] < t)
                    h++;

                if (h < hl.length && hl[h] == t)
                {
                    i++;
                    continue;
                }
            }

            if (skipMs > 0 && t - lastDrawn < skipMs)
            {
                var j:Int = lowerBoundFrom(
                    times,
                    n,
                    lastDrawn + skipMs,
                    i + 1
                );

                skippedNotes += j - i;
                i = j;
                continue;
            }

            var y:Float = sy + dir * (t - songTime) * pxPerMs;

            if (lens != null && lens[i] > 0)
            {
                hold(k, cx, y, t, t + lens[i], tEnd, songTime, dir);
            }

            centred(noteId, cx, y);

            drawnNotes++;
            lastDrawn = t;
            i++;
        }

        mergedNotes += lane.notesBefore(i)
            - lane.notesBefore(first)
            - (i - first);
    }
}

	function hold(k:Int, cx:Float, fromY:Float, fromT:Float, endT:Float, tEnd:Float, songTime:Float, dir:Float):Void
	{
		var piece:Int = skin.holdPiece[k];
		var cap:Int = skin.holdEnd[k];
		var pw:Float = skin.tileW[piece];
		var capped:Bool = endT < tEnd && cap >= 0;
		var stopT:Float = capped ? endT : tEnd;
		var len:Float = (stopT - fromT) * pxPerMs;
		if(len >= 0.5) {
			var y:Float = dir > 0 ? fromY : fromY - len;
			quad(piece, cx - pw / 2, y, 1, len / skin.tileH[piece]);
		}
		if (capped) {
			var endY:Float = fromY + dir * (len - 1);
			var cw:Float = skin.tileW[cap];
			var ch:Float = skin.tileH[cap];

			if (dir > 0) quad(cap, cx - cw / 2, endY, 1, 1);
			else quad(cap, cx - cw / 2, endY, 1, -1);
		}
	}

	static inline function lowerBoundFrom(a:Array<Float>, n:Int, t:Float, from:Int):Int
	{
		var lo:Int = from, step:Int = 1, hi:Int = from;
		while(hi < n && a[hi] < t) {
			lo = hi + 1;
			hi += step;
			step <<= 1;
		}
		if(hi > n) hi = n;
		while(lo < hi) {
			var mid:Int = (lo + hi) >>> 1;
			if (a[mid] < t) lo = mid + 1;
			else hi = mid;
		}
		return lo;
	}

	override function draw():Void
	{
		if (graphic == null) return;
		for (cam in cameras) {
			if(cam == null || !cam.visible || !cam.exists) continue;
			for (side in 0...2) {
				var n:Int = sideQuads[side];
				if(n == 0) continue;
				var ids:Vector<Int> = sideIndices[side];
				var tr:Vector<Float> = sideTransforms[side];
				var ct:ColorTransform = tint[side];
				var item:FlxDrawQuadsItem = cam.startQuadBatch(graphic, false, false, null, smooth, null);
				for (q in 0...n) {
					var o:Int = q * 6;
					mtx.setTo(tr[o], tr[o + 1], tr[o + 2], tr[o + 3], tr[o + 4], tr[o + 5]);
					item.addQuad(frames[ids[q]], mtx, ct);
				}
			}
		}
	}

	override function destroy():Void
	{
		for (f in frames) f.destroy();
		frames = [];
		if(graphic != null) {
			graphic.persist = false;
			graphic.destroy();
		}
		graphic = null;
		if(skin != null) skin.dispose();
		skin = null;
		super.destroy();
	}
}
