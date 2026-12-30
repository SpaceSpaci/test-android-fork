package states;

import flixel.FlxSubState;

import flixel.effects.FlxFlicker;
import lime.app.Application;

class FlashingState extends MusicBeatState
{
	public static var leftState:Bool = false;

	var isYes:Bool = true;
	var texts:FlxTypedSpriteGroup<FlxText>;
	var bg:FlxSprite;

	override function create()
	{
		super.create();

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		add(bg);

		texts = new FlxTypedSpriteGroup<FlxText>();
		texts.alpha = 0.0;
		add(texts);

		var warnText:FlxText = new FlxText(0, 0, FlxG.width,
			"Hey, watch out!\n
			This Mod contains some flashing lights!\n
			Do you wish to disable them?");
		warnText.setFormat(Paths.font("jetbrains.ttf"), 32, FlxColor.WHITE, CENTER);
		warnText.screenCenter(Y);
		texts.add(warnText);

		final keys = ["Yes", "No"];
		for (i in 0...keys.length) {
			// width 0 = the text is only as wide as the word, so Yes and No don't overlap
			final button = new FlxText(0, 0, 0, keys[i]);
			button.setFormat(Paths.font("jetbrains.ttf"), 32, FlxColor.WHITE, CENTER);
			button.x = (FlxG.width / 2) + (128 * i) - 80 - (button.width / 2);
			button.y = (warnText.y + warnText.height) + 24;
			texts.add(button);
		}

		FlxTween.tween(texts, {alpha: 1.0}, 0.5, {
			onComplete: (_) -> updateItems()
		});
	}

	override function update(elapsed:Float)
	{
		if(leftState) {
			super.update(elapsed);
			return;
		}
		var back:Bool = controls.BACK;
		if (controls.UI_LEFT_P || controls.UI_RIGHT_P) {
			FlxG.sound.play(Paths.sound("scrollMenu"), 0.7);
			isYes = !isYes;
			updateItems();
		}

		var tapped:Int = getTappedButton();
		if (tapped != -1) {
			isYes = (tapped == 0);
			updateItems();
		}

		if (controls.ACCEPT || back || tapped != -1) {
			leftState = true;
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			if(!back) {
				ClientPrefs.data.flashing = !isYes;
				ClientPrefs.saveSettings();
				FlxG.sound.play(Paths.sound('confirmMenu'));
				final button = texts.members[isYes ? 1 : 2];
				FlxFlicker.flicker(button, 1, 0.1, false, true, function(flk:FlxFlicker) {
					new FlxTimer().start(0.5, function (tmr:FlxTimer) {
						FlxTween.tween(texts, {alpha: 0}, 0.2, {
							onComplete: (_) -> MusicBeatState.switchState(new TitleState())
						});
					});
				});
			} else {
				FlxG.sound.play(Paths.sound('cancelMenu'));
				FlxTween.tween(texts, {alpha: 0}, 1, {
					onComplete: (_) -> MusicBeatState.switchState(new TitleState())
				});
			}
		}
		super.update(elapsed);
	}

	// returns 0 for Yes, 1 for No, -1 for nothing
	function getTappedButton():Int
	{
		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
			if (touch.justPressed)
				return buttonAt(touch.x, touch.y);
		#end

		#if FLX_MOUSE
		if (FlxG.mouse.justPressed)
			return buttonAt(FlxG.mouse.x, FlxG.mouse.y);
		#end

		return -1;
	}

	function buttonAt(px:Float, py:Float):Int
	{
		final pad:Float = 24; // bigger tap area for fingers
		for (i in 0...2) {
			final b = texts.members[i + 1];
			if (px >= b.x - pad && px <= b.x + b.width + pad && py >= b.y - pad && py <= b.y + b.height + pad)
				return i;
		}
		return -1;
	}

	function updateItems() {
		// it's clunky but it works.
		texts.members[1].alpha = isYes ? 1.0 : 0.6;
		texts.members[2].alpha = isYes ? 0.6 : 1.0;
	}
}
