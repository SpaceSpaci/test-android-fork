package notefield;

import notefield.cache.BinCache;
import notefield.cache.BinCache.CacheEntry;
import notefield.chart.ChartLoader;
import notefield.play.Lanes;
import notefield.play.NoteLayer;
import notefield.play.NoteSkin;
import notefield.play.NoteStore;
import notefield.play.NoteBlock;
import notefield.play.NoteBlock.LaneData;
import objects.Character;
import backend.Song;
import backend.Conductor;
import backend.ClientPrefs;

// no Note objects in here, they were too slow lmao
class Playfield
{
	static var SINGS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public static var cache:BinCache;

	// unsaved editor charts play straight from memory
	public static var memEntry:CacheEntry = null;
	public static var stash:Array<Array<Dynamic>> = null;
	static var pending:Dynamic = null;
	// the editor keeps its notes packed, this adds them to the builder
	static var pendingMore:notefield.chart.NoteBuilder->Void = null;

	public var store:NoteStore;
	public var layer:NoteLayer;

	public var chartNotesPassed:Float = 0;
	public var oppChartNotesPassed:Float = 0;
	public var chartNPS:Float = 0;
	public var oppChartNPS:Float = 0;
	public var chartMaxNPS:Float = 0;
	public var oppChartMaxNPS:Float = 0;

	var game:PlayState;
	var seen:Array<Float> = [];
	var statsTxt:FlxText;

	// first note nobody judged yet per lane (block, index)
	var curB:Array<Int> = [];
	var curI:Array<Int> = [];
	var holdEnd:Array<Float> = [];
	var maniaKeys:Int = 4;
    var mappedSourceLanes:Array<Array<Int>> = [];
	var middleScroll:Bool = false;
    var selectedSource:Int = -1;
	var skipBefore:Float = Math.NEGATIVE_INFINITY;
	var pl:LaneData;
	var wasBot:Bool;

	public static function threads():Int
{
    #if android
    return 1;
    #else
    if (ClientPrefs.data.noteLoadThreads > 0)
        return ClientPrefs.data.noteLoadThreads;

    var n:Null<Int> = Std.parseInt(Sys.getEnv('NUMBER_OF_PROCESSORS'));

    if (n == null || n < 1)
        n = 4;

    return n > 16 ? 16 : n;
    #end
}

	// each song gets its own cache: data/<song>/<song>-cache.thrc
	public static function cacheFor(chart:String):BinCache
	{
		var dir:String = haxe.io.Path.directory(notefield.chart.ThrChart.diskPath(chart).split('\\').join('/'));
		if(dir.length > 0 && !sys.FileSystem.exists(dir)) sys.FileSystem.createDirectory(dir);
		var file:String = (dir.length > 0 ? dir + '/' : '') + haxe.io.Path.withoutDirectory(dir) + '-cache.thrc';
		if(cache == null || cache.path != file) cache = new BinCache(file);
		return cache;
	}

	// builds the cache, fine to run off the main thread
	public static function prepare(path:String)
	{
		var file:String = path.split('\\').join('/');
		var files:Array<String> = ClientPrefs.data.runSplitCharts ? ChartLoader.splitFiles(file) : [file];
		// file name only, move the folder around all you want
		var key:String = haxe.io.Path.withoutDirectory(file).toLowerCase() + (files.length > 1 ? '|layered' : '');
		return ChartLoader.entryFor(cacheFor(file), key, files, threads());
	}

	// yoink the notes so playstate doesnt make a Note for every single one
	public static function fromEditor(song:Dynamic, ?more:notefield.chart.NoteBuilder->Void)
	{
		pendingMore = more;
		var secs:Array<Dynamic> = song.notes;
		stash = [];
		for (sec in secs) {
			stash.push(sec.sectionNotes);
			sec.sectionNotes = [];
		}
		pending = song;
		memEntry = null;
	}

	public static inline function hasPending():Bool
		return pending != null;

	// loading screen thread goes brrr
	public static function buildPending()
	{
		var song:Dynamic = pending;
		pending = null;
		if(song == null) return;
		// no folder yet?? use the one it'll get
		var where:String = Song.chartPath;
		if(where == null) where = Paths.getSharedPath('data/' + Paths.formatToSongPath(Std.string(song.song)) + '/chart.json');
		var c:BinCache = cacheFor(where);
		var r = ChartLoader.fromSong(song, stash, pendingMore);
		pendingMore = null;
		ChartLoader.status = 'making cache';
		memEntry = c.store('editor-chart', Std.string(Date.now().getTime()), r.meta, r.builder, threads());
		ChartLoader.status = null;
	}

	// give the notes back, or pass null and forget about them
	public static function giveBack(song:Dynamic)
	{
		if(stash != null && song != null && song.notes != null) {
			var secs:Array<Dynamic> = song.notes;
			for (i in 0...secs.length) if(i < stash.length) secs[i].sectionNotes = stash[i];
		}
		stash = null;
		memEntry = null;
		pending = null;
		pendingMore = null;
	}

	public function new(game:PlayState, path:String)
	{
		this.game = game;
		var entry = path == null ? memEntry : prepare(path);
		if(entry == null) throw 'no chart to play';
		// songSpeed doesnt exist yet here, cool
		var spd:Float = PlayState.SONG.speed;
		switch (ClientPrefs.getGameplaySetting('scrolltype')) {
			case 'multiplicative': spd *= ClientPrefs.getGameplaySetting('scrollspeed');
			case 'constant': spd = ClientPrefs.getGameplaySetting('scrollspeed');
		}
		store = new NoteStore(cache, entry, mergeFor(spd));
		var mode:String = ClientPrefs.data.noteStreamMode;
		// auto = only charts too fat for one block
		if (mode == 'On' || (mode == 'Auto' && entry.blocks.length > 1)) store.startStream(Math.max(0, Conductor.songPosition), ClientPrefs.data.noteStreamAhead * 1000);
		else store.loadAll();

		var down:Bool = ClientPrefs.data.downScroll;
		var middle:Bool = ClientPrefs.data.middleScroll;
		middleScroll = middle;
		var splashes:Bool = ClientPrefs.data.splashAlpha > 0;
		var keys:Int = store.keys;
		layer = new NoteLayer(store, new NoteSkin(keys, splashes));
		for (side in 0...2) for(k in 0...keys) layer.strumX.push(Lanes.strumX(keys, k, side, middle));
		layer.downscroll = down;
		layer.strumY = down ? FlxG.height - 150 : 50;
		layer.farY = down ? 0 : FlxG.height;
		layer.nearY = down ? FlxG.height : 0;
		layer.pxPerMs = 0.45 * game.songSpeed;
		layer.skipPx = ClientPrefs.data.noteDrawSkip;
		layer.smooth = ClientPrefs.data.antialiasing;
		layer.showOpponent = ClientPrefs.data.opponentStrums;
		layer.setOpponentAlpha(middle ? 0.35 : 1);
		layer.stepMs = Conductor.stepCrochet;
		layer.splashPlayer = splashes;
		layer.splashOpp = splashes;
		layer.cameras = [game.camHUD];
		game.noteGroup.add(layer);

		for (l in 0...store.laneCount) {
			seen.push(Math.NEGATIVE_INFINITY);
			curB.push(0);
			curI.push(0);
			holdEnd.push(Math.NEGATIVE_INFINITY);
		}
		wasBot = game.cpuControlled;

		rebuildMania(backend.NoteInfo.normalizeMania(PlayState.mania));

		if (ClientPrefs.data.showNoteStats) {
			statsTxt = new FlxText(10, 0, 460, '', 16);
			statsTxt.setFormat(Paths.font('jetbrains.ttf'), 16, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
			statsTxt.borderSize = 1.25;
			statsTxt.cameras = [game.camHUD];
			game.add(statsTxt);
		}
	}

	
public function rebuildMania(newMania:Int):Void
{
    maniaKeys = backend.NoteInfo.getLaneCount(newMania);

    mappedSourceLanes = [];

    for (i in 0...(maniaKeys * 2))
        mappedSourceLanes.push([]);

    for (sourceLane in 0...store.laneCount)
    {
        var side:Int = sourceLane < store.keys
            ? NoteStore.OPP
            : NoteStore.PLAYER;

        var originalLane:Int = sourceLane % store.keys;

        var targetLane:Int = backend.NoteInfo.mapLane(
            originalLane,
            store.keys,
            maniaKeys
        );

        mappedSourceLanes[
            side * maniaKeys + targetLane
        ].push(sourceLane);
    }

    // Preserve playback position.
    skipBefore = store.songTime;
    layer.skipBefore = skipBefore;

    // Reposition judgement cursors without resetting
    // previous hit history or active sustain chains.
    curB = [];
    curI = [];

    var startBlock:Int = store.blockAt(skipBefore);

    for (i in 0...store.laneCount)
    {
        curB.push(startBlock);
        curI.push(0);
    }

    layer.rebuildManiaMapping(newMania);

    layer.strumX = [];

    for (side in 0...2)
    {
        for (k in 0...maniaKeys)
        {
            layer.strumX.push(
                Lanes.strumX(
                    maniaKeys,
                    k,
                    side,
                    middleScroll
                )
            );
        }
    }
}
	
	static function mergeFor(speed:Float):Float
		return speed > 0 ? ClientPrefs.data.noteStackMerge / (0.45 * speed) : 0;

	public function update(elapsed:Float, time:Float):Void
	{
		store.songTime = time;

		var bot:Bool = game.cpuControlled;
		layer.manual = !bot;
		if(bot) skipTo(time);
		else if(!game.endingSong) play(elapsed, time);
		if(bot != wasBot) {
			wasBot = bot;
			if(!bot) game.updateScore(false, false);
		}

		layer.pxPerMs = 0.45 * game.songSpeed;
		store.mergeMs = mergeFor(game.songSpeed); // only blocks decoded after this, whatever
		layer.stepMs = Conductor.stepCrochet;
		layer.render(time);

		sing(time, bot);
		stats(time, bot);
	}

function play(elapsed:Float, time:Float):Void
{
    var late:Float = time - Conductor.safeZoneOffset;
    var binds:Array<String> = @:privateAccess game.keysArray;

    for (k in 0...maniaKeys)
    {
        var target:Int = maniaKeys + k;
        var down:Bool = k < binds.length && Controls.instance.pressed(binds[k]);

        var activeHolds:Int = 0;
        var releasedHolds:Int = 0;

        for (source in mappedSourceLanes[target])
        {
            layer.pressed[source] = down;

            if (holdEnd[source] > time)
            {
                if (down)
                {
                    activeHolds++;
                }
                else
                {
                    if (holdEnd[source] - time > Conductor.stepCrochet)
                        releasedHolds++;

                    holdEnd[source] = Math.NEGATIVE_INFINITY;
                    layer.hitLen[source] = 0;
                }
            }
        }

        // Sustain animation and health tracking.
        if (activeHolds > 0)
        {
            if (game.boyfriend != null)
                game.boyfriend.holdTimer = 0;

            if (Conductor.stepCrochet > 0)
            {
                game.health += 0.023
                    * game.healthGain
                    * elapsed
                    * 1000
                    * game.playbackRate
                    / Conductor.stepCrochet
                    * activeHolds;
            }
        }

        // Count every prematurely released mapped sustain.
        if (releasedHolds > 0)
            miss(k, releasedHolds);

        // Process notes that have passed their hit window.
        var missed:Int = 0;

        while (peekTarget(k) < late)
        {
            if (selectedSource < 0)
                break;

            curI[selectedSource]++;
            missed++;
        }

        if (missed > 0)
            miss(k, missed);
    }
}

	// next note nobody judged in this lane, lane data goes in pl
	
function peekSource(l:Int):Float
{
    if (store == null || store.blocks == null)
        return Math.POSITIVE_INFINITY;

    if (l < 0 || l >= store.laneCount
        || l >= curB.length
        || l >= curI.length)
        return Math.POSITIVE_INFINITY;

    var blocks:Array<NoteBlock> = store.blocks;

    if (curB[l] < 0)
        curB[l] = 0;

    if (curI[l] < 0)
        curI[l] = 0;

    while (curB[l] < blocks.length)
    {
        var b:NoteBlock = blocks[curB[l]];

        if (b == null)
        {
            curB[l]++;
            curI[l] = 0;
            continue;
        }

        var lanes:Array<LaneData> = b.lanes;

        if (lanes == null)
        {
            if (b.endMs < store.songTime - 2000)
            {
                curB[l]++;
                curI[l] = 0;
                continue;
            }

            return Math.POSITIVE_INFINITY;
        }

        if (l >= lanes.length)
        {
            curB[l]++;
            curI[l] = 0;
            continue;
        }

        pl = lanes[l];

        if (pl == null || pl.times == null || pl.n <= 0)
        {
            curB[l]++;
            curI[l] = 0;
            continue;
        }

        if (curI[l] == 0 && skipBefore > b.startMs)
        {
            curI[l] = pl.lowerBound(skipBefore);

            if (curI[l] < 0)
                curI[l] = 0;

            if (curI[l] > pl.n)
                curI[l] = pl.n;
        }

        if (curI[l] < pl.n && curI[l] < pl.times.length)
            return pl.times[curI[l]];

        curB[l]++;
        curI[l] = 0;
    }

    return Math.POSITIVE_INFINITY;
}

function peekTarget(k:Int):Float
{
    selectedSource = -1;

    var target:Int = maniaKeys + k;
    if (target < 0 || target >= mappedSourceLanes.length)
        return Math.POSITIVE_INFINITY;

    var earliest:Float = Math.POSITIVE_INFINITY;

    for (source in mappedSourceLanes[target])
    {
        var t:Float = peekSource(source);

        if (t < earliest)
        {
            earliest = t;
            selectedSource = source;
        }
    }

    return earliest;
}

	public function skipTo(t:Float):Void
{
    skipBefore = t;
    layer.skipBefore = t;

    var b:Int = store.blockAt(t);

    for (source in store.keys...store.laneCount)
    {
        curB[source] = b;
        curI[source] = 0;
    }
}		
   
public function press(k:Int, pos:Float):Bool
{
    if (game == null || store == null || layer == null)
        return false;

    if (k < 0 || k >= maniaKeys)
        return false;

    if (game.strumsBlocked == null
        || k >= game.strumsBlocked.length
        || game.strumsBlocked[k])
        return false;

    var target:Int = maniaKeys + k;

    if (mappedSourceLanes == null
        || target < 0
        || target >= mappedSourceLanes.length
        || mappedSourceLanes[target] == null)
        return false;

    var firstTime:Float = peekTarget(k);

    if (selectedSource < 0
        || Math.abs(firstTime - pos) > Conductor.safeZoneOffset)
        return false;

    var hitAny:Bool = false;

    for (source in mappedSourceLanes[target])
    {
        // Validate source lane.
        if (source < 0 || source >= store.laneCount)
            continue;

        if (source >= curI.length || source >= curB.length)
            continue;

        if (source >= holdEnd.length)
            continue;

        // Validate layer arrays.
        if (source >= layer.pressT.length
            || source >= layer.hits.length
            || source >= layer.hitT.length
            || source >= layer.hitLen.length
            || source >= layer.splashT.length)
            continue;

        var t:Float = peekSource(source);

        if (Math.abs(t - firstTime) > 0.01)
            continue;

        if (Math.abs(t - pos) > Conductor.safeZoneOffset)
            continue;

        var data:LaneData = pl;

        if (data == null || data.times == null
            || curI[source] < 0
            || curI[source] >= data.n
            || curI[source] >= data.times.length)
            continue;

        if (layer.hits[source] == null)
            layer.hits[source] = [];

        var callbackArgs:Array<Dynamic> = [-1, k, '', false];

        // Pre-hit callbacks.
        var result:Dynamic = game.callOnLuas(
            'goodNoteHitPre',
            callbackArgs
        );

        if (result != psychlua.LuaUtils.Function_Stop
            && result != psychlua.LuaUtils.Function_StopHScript
            && result != psychlua.LuaUtils.Function_StopAll)
        {
            result = game.callOnHScript(
                'goodNoteHitPre',
                [null]
            );
        }

        if (result == psychlua.LuaUtils.Function_Stop)
            continue;

        var len:Float = (
            data.lens != null
            && curI[source] < data.lens.length
        ) ? data.lens[curI[source]] : 0;

        curI[source]++;

        layer.pressT[source] = pos;
        layer.hits[source].push(t);
        layer.hitT[source] = pos;
        layer.hitLen[source] = len > 0
            ? t + len - pos
            : 0;

        holdEnd[source] = len > 0
            ? t + len
            : Math.NEGATIVE_INFINITY;

        if (game.combo < 2147483647)
            game.combo++;

        var rating:backend.Rating = @:privateAccess game.popUpScore(
            null,
            Math.abs(t - pos + ClientPrefs.data.ratingOffset)
        );

        if (rating != null && rating.noteSplash)
            layer.splashT[source] = pos;

        game.health += 0.023 * game.healthGain;

        // Confirm player receptor.
        if (game.playerStrums != null
            && game.playerStrums.members != null
            && k < game.playerStrums.members.length)
        {
            var strum = game.playerStrums.members[k];

            if (strum != null)
                strum.playConfirm();
        }

        if (game.boyfriend != null)
        {
            game.boyfriend.playAnim(SINGS[k % 4], true);
            game.boyfriend.holdTimer = 0;
        }

        // Post-hit callbacks.
        result = game.callOnLuas(
            'goodNoteHit',
            callbackArgs
        );

        if (result != psychlua.LuaUtils.Function_Stop
            && result != psychlua.LuaUtils.Function_StopHScript
            && result != psychlua.LuaUtils.Function_StopAll)
        {
            game.callOnHScript(
                'goodNoteHit',
                [null]
            );
        }

        game.codenameHit(null, k, true, false);

        hitAny = true;
    }

    return hitAny;
}
	// a bunch of notes flew by this frame, count em all at once
function miss(k:Int, n:Int):Void
{
    if (n <= 0)
        return;

    if (game.instakillOnMiss)
{
    if (game.vocals != null)
        game.vocals.volume = 0;

    if (game.opponentVocals != null)
        game.opponentVocals.volume = 0;

    @:privateAccess game.doDeathCheck(true);
}

    var last:Int = game.combo;
    game.combo = 0;

    game.health -= game.pressMissDamage * n * game.healthLoss;
    game.songScore -= 10 * n;

    if (!game.endingSong)
        game.songMisses += n;

    game.totalPlayed += n;
    game.RecalculateRating(true);

    var ch:Character = game.boyfriend;

    if (ch != null && ch.hasMissAnimations)
    {
        ch.playAnim(SINGS[k % 4] + 'miss', true);

        if (last > 5 && game.gf != null && game.gf.hasAnimation('sad'))
        {
            game.gf.playAnim('sad');
            game.gf.specialAnim = true;
        }
    }

    if (game.vocals != null)
    game.vocals.volume = 0;

    // Notify scripts once for every missed cached note.
    for (i in 0...n)
    {
        var result:Dynamic = game.callOnLuas(
            'noteMiss',
            [-1, k, '', false]
        );

        if (result != psychlua.LuaUtils.Function_Stop
            && result != psychlua.LuaUtils.Function_StopHScript
            && result != psychlua.LuaUtils.Function_StopAll)
        {
            game.callOnHScript('noteMiss', [null]);
        }

        game.codenameMiss(null, k, false);
    }
}
	
function sing(t:Float, bot:Bool):Void
{
    var keys:Int = store.keys;

    for (l in 0...(bot ? store.laneCount : keys))
    {
        var hit:Float = store.lastBefore(l, t);
        var len:Float = store.lastLen;
        var holding:Bool = len > 0 && hit + len > t;

        if (hit <= seen[l] && !holding)
            continue;

        var fresh:Bool = hit > seen[l];
        seen[l] = hit;

        var isOpponent:Bool = l < keys;		
if (keys <= 0)
    continue;
		
        var lane:Int = l % keys;
        var ch:Character = isOpponent ? game.dad : game.boyfriend;

        if (ch == null)
            continue;

        if (fresh)
        {
            ch.playAnim(SINGS[lane % 4], true);

            var callback:String = isOpponent
                ? 'opponentNoteHit'
                : 'goodNoteHit';

            var args:Array<Dynamic> = [-1, lane, '', false];

            var result:Dynamic = game.callOnLuas(callback, args);

            if (result != psychlua.LuaUtils.Function_Stop
                && result != psychlua.LuaUtils.Function_StopHScript
                && result != psychlua.LuaUtils.Function_StopAll)
            {
                game.callOnHScript(callback, [null]);
            }

            game.codenameHit(
                null,
                lane,
                !isOpponent,
                isOpponent
            );
        }

        if (holding)
            ch.holdTimer = 0;
    }
}

	function stats(t:Float, bot:Bool):Void
	{
		chartNotesPassed = store.passed(t, NoteStore.PLAYER);
		oppChartNotesPassed = store.passed(t, NoteStore.OPP);
		chartNPS = chartNotesPassed - store.passed(t - 1000, NoteStore.PLAYER);
		oppChartNPS = oppChartNotesPassed - store.passed(t - 1000, NoteStore.OPP);
		if(chartNPS > chartMaxNPS) chartMaxNPS = chartNPS;
		if(oppChartNPS > oppChartMaxNPS) oppChartMaxNPS = oppChartNPS;

		game.setOnScripts('chartNotesPassed', chartNotesPassed);
		game.setOnScripts('oppChartNotesPassed', oppChartNotesPassed);
		game.setOnScripts('chartNPS', chartNPS);
		game.setOnScripts('oppChartNPS', oppChartNPS);
		game.setOnScripts('chartMaxNPS', chartMaxNPS);
		game.setOnScripts('oppChartMaxNPS', oppChartMaxNPS);
		game.setOnScripts('chartNotesLoaded', store.chartNotesLoaded);
		luaVars();

		if(bot && game.scoreTxt != null) {
			var line:String = 'Notes: ' + num(chartNotesPassed) + ' / ' + num(store.totals[NoteStore.PLAYER])
				+ ' | NPS: ' + num(chartNPS) + ' (Max ' + num(chartMaxNPS) + ')';
			if(game.scoreTxt.text != line) game.scoreTxt.text = line;
		}

		if(statsTxt != null) {
			var s:String = 'Rendered Notes: ' + num(layer.drawnNotes) + ' (Max ' + num(layer.maxDrawn) + ')'
				+ '\nSkipped: ' + num(layer.skippedNotes)
				+ '\nIn Memory: ' + num(store.chartNotesLoaded)
				+ '\nCache Load: ' + Math.round(store.cacheLoadSeconds * 1000) + ' ms';
			if(store.streaming)
				s += '\nStream: ' + (store.streamError != null ? 'stopped: ' + store.streamError : store.streamFinished ? 'all ahead ready' : 'ready until ' + Math.round(store.streamMadeUntil / 1000) + 's');
			if(statsTxt.text != s) {
				statsTxt.text = s;
				statsTxt.y = ClientPrefs.data.downScroll ? 60 : FlxG.height - statsTxt.height - 50;
			}
		}
	}

	// old engine names so old lua scripts dont cry
	var luaNotes:Dynamic = {first: 0, written: 0, length: 0, capacity: 0};
	var luaStream:Dynamic = {madeUntil: 0, finished: false};

	function luaVars():Void
	{
		var vars = game.variables;
		luaNotes.written = luaNotes.length = store.chartNotesLoaded;
		luaNotes.capacity = store.chartNoteCount;
		luaStream.madeUntil = store.streamMadeUntil;
		luaStream.finished = store.streamFinished;
		vars.set('amountOfRenderedNotes', layer.drawnNotes);
		vars.set('skippedCount', layer.skippedNotes);
		vars.set('maxRenderedNotes', layer.maxDrawn);
		vars.set('maxSkipped', layer.maxSkipped);
		vars.set('mergedCount', layer.mergedNotes);
		vars.set('maxMerged', layer.maxMerged);
	}

	public function setupVars():Void
	{
		var vars = game.variables;
		vars.set('chartNotes', luaNotes);
		vars.set('chartStream', luaStream);
		vars.set('ffmpegMode', false);
		luaVars();
		game.setOnScripts('chartTotalNotes', store.totals[NoteStore.PLAYER]);
		game.setOnScripts('oppChartTotalNotes', store.totals[NoteStore.OPP]);
		game.setOnScripts('chartNoteCount', store.chartNoteCount);
		game.setOnScripts('chartStreaming', store.streaming);
		game.setOnScripts('keyCount', store.keys);
	}

	static function num(v:Float):String
	{
		var s:String = Std.string(Math.ffloor(v));
		var out:String = '';
		var n:Int = 0;
		var i:Int = s.length;
		while (i > 0) {
			i--;
			out = s.charAt(i) + out;
			if(++n % 3 == 0 && i > 0 && s.charAt(i - 1) != '-') out = ',' + out;
		}
		return out;
	}

	public function destroy():Void
	{
		if (layer != null) {
			if(game.noteGroup != null) game.noteGroup.remove(layer, true);
			layer.destroy();
			layer = null;
		}
		if(store != null) store.dispose();
		store = null;
	}
}
