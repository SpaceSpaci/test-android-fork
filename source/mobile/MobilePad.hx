package mobile;

import flixel.FlxG;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
#if android
import flixel.input.android.FlxAndroidKey;
#end

class MobilePad
{
	static var pad:Sprite = new Sprite();
	static var held:Map<Int, Int> = new Map();
	static var charEditor:Bool = false;
	static var chartEditor:Bool = false;
	static var playing:Bool = false;

	public static function init():Void
	{
		#if android
		FlxG.android.preventDefaultKeys = [FlxAndroidKey.BACK];
		FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, function(e) back(e, KeyboardEvent.KEY_DOWN));
		FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, function(e) back(e, KeyboardEvent.KEY_UP));
		FlxG.stage.addEventListener(Event.ENTER_FRAME, function(_) FlxG.mouse.visible = false);
		#end
		FlxG.stage.addEventListener(TouchEvent.TOUCH_END, release);
		FlxG.stage.addEventListener(Event.RESIZE, function(_) build());
		FlxG.stage.addChild(pad);
		build();
		FlxG.stage.addEventListener(Event.ENTER_FRAME, function(_) {
			var isChar = Std.isOfType(FlxG.state, states.editors.CharacterEditorState);
			var isChart = Std.isOfType(FlxG.state, states.editors.ChartingState);
			var isPlay = Std.isOfType(FlxG.state, states.PlayState) && FlxG.state.subState == null;
			if (isChar != charEditor || isChart != chartEditor || isPlay != playing) {
				charEditor = isChar;
				chartEditor = isChart;
				playing = isPlay;
				build();
			}
		});
		FlxG.stage.window.onTextInput.add(type);
	}

	#if android
	static function back(e:KeyboardEvent, type:String):Void
	{
		if (e.keyCode != (FlxAndroidKey.BACK : Int)) return;
		e.preventDefault();
		send(type, 27); // Esc
	}
	#end

	static function build():Void
	{
		for (code in held) send(KeyboardEvent.KEY_UP, code);
		held = new Map();
		pad.removeChildren();

		var w = FlxG.stage.stageWidth;
		var h = FlxG.stage.stageHeight;
		var s = h * 0.13;

		if (playing) { hitbox(w, h); return; }
		if (chartEditor) chartButtons(h);
		else normalButtons(w, h, s);

		make("KEYS", w - s * 2.4, s * 0.2, s).addEventListener(TouchEvent.TOUCH_END, function(_) {
			FlxG.stage.window.textInputEnabled = true;
		});

		var toggle = make("PAD", w - s * 1.2, s * 0.2, s);
		toggle.addEventListener(TouchEvent.TOUCH_BEGIN, function(_) {
			for (i in 0...pad.numChildren) {
				var c = pad.getChildAt(i);
				if (c != toggle) c.visible = !c.visible;
			}
		});
	}

	static function normalButtons(w:Float, h:Float, s:Float):Void
	{
		function right(label:String, code:Int, col:Int, row:Int)
			button(label, code, w - s * 1.2 * col, h - s * 1.2 * row, s);

		button("LEFT", 37, s * 0.2, h - s * 2.2, s);
		button("DOWN", 40, s * 1.3, h - s * 1.1, s);
		button("UP", 38, s * 1.3, h - s * 3.3, s);
		button("RIGHT", 39, s * 2.4, h - s * 2.2, s);

		right("OK", 13, 1, 1);
		right("ESC", 27, 2, 1);
		right("SPACE", 32, 3, 1);
		right("A", 65, 2, 2);
		right("D", 68, 1, 2);
		right("W", 87, 2, 3);
		right("S", 83, 1, 3);

		if (charEditor) {
			right("SHIFT", 16, 3, 2);
			right("R", 82, 3, 3);
			right("Q", 81, 2, 4);
			right("E", 69, 1, 4);
			right("F1", 112, 3, 4);
		} else
			right("7", 55, 3, 2);
	}

		static function chartButtons(h:Float):Void
	{
		var s = h * 0.085;
		var labels = ["SPACE", "ENTER", "ESC", "W", "S", "R", "A", "D", "DEL",
			"Q", "E", "SHIFT", "Z", "X", "CTRL", "<", ">", "F1",
			"C", "V", "Y", "ALT", "F12", "HOME", "END", "[", "]"];
		var codes = [32, 13, 27, 87, 83, 82, 65, 68, 46,
			81, 69, 16, 90, 88, 17, 37, 39, 112,
			67, 86, 89, 18, 123, 36, 35, 219, 221];

		for (i in 0...labels.length)
		{
			var x = (i % 3) * s * 1.1;
			var y = h - s * 1.1 * (9 - Std.int(i / 3));
			var c = codes[i];
			if (c == 16 || c == 17 || c == 18) lock(labels[i], c, x, y, s);
			else button(labels[i], c, x, y, s);
		}
	}

	// SHIFT and CTRL: tap once to hold, tap again to let go
	static function lock(label:String, code:Int, x:Float, y:Float, s:Float):Void
	{
		var on = false;
		var b = make(label, x, y, s);
		b.alpha = 0.5;
		b.addEventListener(TouchEvent.TOUCH_BEGIN, function(_) {
			on = !on;
			b.alpha = on ? 1 : 0.5;
			if (on) held.set(-code, code);
			else held.remove(-code);
			send(on ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, code);
		});
	}

		static function hitbox(w:Float, h:Float):Void
	{
		var codes = [37, 40, 38, 39];
		var colors = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];
		for (i in 0...4)
		{
			var code = codes[i];
			var lane = new Sprite();
			lane.graphics.beginFill(colors[i], 0.12);
			lane.graphics.drawRect(0, 0, w / 4, h * 0.85);
			lane.graphics.endFill();
			lane.x = i * w / 4;
			lane.y = h * 0.15;
			lane.addEventListener(TouchEvent.TOUCH_BEGIN, function(e:TouchEvent) {
				held.set(e.touchPointID, code);
				send(KeyboardEvent.KEY_DOWN, code);
			});
			pad.addChild(lane);
		}
		button("PAUSE", 27, w / 2 - h * 0.065, 0, h * 0.13);
	}

	static function make(label:String, x:Float, y:Float, s:Float):Sprite
	{
		var b = new Sprite();
		b.graphics.beginFill(0x000000, 0.4);
		b.graphics.drawRoundRect(0, 0, s, s, 24);
		b.graphics.endFill();

		var t = new TextField();
		t.defaultTextFormat = new TextFormat("_sans", Std.int(s * 0.25), 0xFFFFFF, null, null, null, null, null, "center");
		t.width = s;
		t.height = s * 0.5;
		t.y = s * 0.33;
		t.text = label;
		t.mouseEnabled = false;
		t.selectable = false;
		b.addChild(t);

		b.x = x;
		b.y = y;
		pad.addChild(b);
		return b;
	}

	static function button(label:String, code:Int, x:Float, y:Float, s:Float):Void
	{
		make(label, x, y, s).addEventListener(TouchEvent.TOUCH_BEGIN, function(e:TouchEvent) {
			held.set(e.touchPointID, code);
			send(KeyboardEvent.KEY_DOWN, code);
		});
	}

	static function release(e:TouchEvent):Void
	{
		if (!held.exists(e.touchPointID)) return;
		send(KeyboardEvent.KEY_UP, held.get(e.touchPointID));
		held.remove(e.touchPointID);
	}

	static function type(text:String):Void
	{
		for (i in 0...text.length)
		{
			var c:Int = text.charCodeAt(i);
			var k:Int = text.charAt(i).toUpperCase().charCodeAt(0);
			if (!((k >= 48 && k <= 57) || (k >= 65 && k <= 90) || k == 32)) k = 0;
			FlxG.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, c, k));
			FlxG.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, true, c, k));
		}
	}

	static function send(type:String, code:Int):Void
	{
		var charCode:Int = 0;
		if ((code >= 48 && code <= 57) || (code >= 65 && code <= 90))
			charCode = code;
		FlxG.stage.dispatchEvent(new KeyboardEvent(type, true, true, charCode, code));
	}
}
