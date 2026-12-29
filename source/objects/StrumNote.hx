package objects;

import backend.animation.PsychAnimationController;
import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;
import backend.NoteInfo;

class StrumNote extends FlxSprite
{
    public var rgbShader:RGBShaderReference;
    public var resetAnim:Float = 0;

    private var noteData:Int = 0;
    private var mania:Int = 3;

    public var direction:Float = 90;
    public var downScroll:Bool = false;
    public var sustainReduce:Bool = true;

    private var player:Int;

    public var texture( default, set ):String = null;

    private function set_texture( value:String ):String
    {
        if( texture != value )
        {
            texture = value;
            reloadNote( );
        }
        return value;
    }

    public var useRGBShader:Bool = true;

    // stolen code from s2x lfmao
    static final CONFIRM_HOLD_TIME:Float = 0.15;

    var confirmHoldTimer:Float = -1;

    public function new( x:Float, y:Float, leData:Int, player:Int, ?mania:Int = -1 )
    {
        animation = new PsychAnimationController( this );

        rgbShader = new RGBShaderReference( this, Note.initializeGlobalRGBShader( leData ) );
        rgbShader.enabled = false;
        if( PlayState.SONG != null && PlayState.SONG.disableNoteRGB )
            useRGBShader = false;

        var arr:Array<FlxColor> = null;

if (leData >= 0)
{
    if (PlayState.isPixelStage)
    {
        if (leData < ClientPrefs.data.arrowRGBPixel.length)
            arr = ClientPrefs.data.arrowRGBPixel[leData];
    }
    else
    {
        if (leData < ClientPrefs.data.arrowRGB.length)
            arr = ClientPrefs.data.arrowRGB[leData];
    }
}

if (arr != null && arr.length >= 3)
{
    @:bypassAccessor
    {
        rgbShader.r = arr[0];
        rgbShader.g = arr[1];
        rgbShader.b = arr[2];
    }
}

        this.noteData = leData;
        this.player = player;
        this.mania = NoteInfo.normalizeMania(mania < 0 ? PlayState.mania : mania);
        this.ID = noteData;
        super( x, y );

        var skin:String = null;
        if( PlayState.SONG != null && PlayState.SONG.arrowSkin != null && PlayState.SONG.arrowSkin.length > 1 )
            skin = PlayState.SONG.arrowSkin;
        else
            skin = Note.defaultNoteSkin;

        var customSkin:String = skin + Note.getNoteSkinPostfix( );
        if( Paths.fileExists( 'images/$customSkin.png', IMAGE ) )
            skin = customSkin;

        this.animation.callback = onAnimationFrame;
        this.animation.finishCallback = onAnimationFinished;

        texture = skin; // Load texture and anims
        scrollFactor.set( );
        playAnim( 'static' );
    }

    function onAnimationFrame( name:String, frameNumber:Int, frameIndex:Int ):Void
    {
        // Do nothing.
    }

    function onAnimationFinished( name:String ):Void
    {
        if( player == 1 && name == 'confirm' )
        {
            confirmHoldTimer = 0;
        }
    }

    public function reloadNote( )
    {
        var lastAnim:String = null;
        if( animation.curAnim != null )
            lastAnim = animation.curAnim.name;

        if( PlayState.isPixelStage )
        {
            loadGraphic( Paths.image( 'pixelUI/' + texture ) );
            width = width / 4;
            height = height / 5;
            loadGraphic( Paths.image( 'pixelUI/' + texture ), true, Math.floor( width ), Math.floor( height ) );

            antialiasing = false;
            setGraphicSize( Std.int( width * PlayState.daPixelZoom ) );

            animation.add( 'green', [6] );
            animation.add( 'red', [7] );
            animation.add( 'blue', [5] );
            animation.add( 'purple', [4] );
            var safeMania:Int = Std.int(Math.max(NoteInfo.minMania, Math.min(NoteInfo.maxMania, mania)));
var laneCount:Int = NoteInfo.getLaneCount(safeMania);
var lane:Int = noteData;

if (lane < 0 || lane >= laneCount)
    lane = 0;

var directionName:String = NoteInfo.strumDirs[safeMania][lane];
var pixelDirection:Int = 0;

switch (directionName)
{
    case 'arrowLEFT':
        pixelDirection = 0;

    case 'arrowDOWN':
        pixelDirection = 1;


public function reloadNote()
{
    var lastAnim:String = null;

    if (animation.curAnim != null)
        lastAnim = animation.curAnim.name;

    var safeMania:Int = NoteInfo.normalizeMania(mania);
    var directionName:String = NoteInfo.getStrumDir(safeMania, noteData);

    if (PlayState.isPixelStage)
    {
        loadGraphic(Paths.image('pixelUI/' + texture));

        width = width / 4;
        height = height / 5;

        loadGraphic(
            Paths.image('pixelUI/' + texture),
            true,
            Math.floor(width),
            Math.floor(height)
        );

        antialiasing = false;
        setGraphicSize(Std.int(width * PlayState.daPixelZoom));

        animation.add('green', [6]);
        animation.add('red', [7]);
        animation.add('blue', [5]);
        animation.add('purple', [4]);

        var pixelDirection:Int = 0;

        switch (directionName)
        {
            case 'arrowLEFT':
                pixelDirection = 0;

            case 'arrowDOWN':
                pixelDirection = 1;

            case 'arrowUP':
                pixelDirection = 2;

            case 'arrowRIGHT':
                pixelDirection = 3;

            default:
                pixelDirection = 0;
        }

        animation.add('static', [pixelDirection]);
        animation.add('pressed', [pixelDirection + 4, pixelDirection + 8], 12, false);
        animation.add(
            'confirm',
            [pixelDirection + 12, pixelDirection + 16],
            directionName == 'arrowUP' ? 12 : 24,
            false
        );
    }
    else
    {
        frames = Paths.getSparrowAtlas(texture);

        animation.addByPrefix('green', 'arrowUP');
        animation.addByPrefix('blue', 'arrowDOWN');
        animation.addByPrefix('purple', 'arrowLEFT');
        animation.addByPrefix('red', 'arrowRIGHT');

        antialiasing = ClientPrefs.data.antialiasing;
        setGraphicSize(Std.int(width * 0.7));

        var staticPrefix:String = directionName;
        var pressedPrefix:String = '';
        var confirmPrefix:String = '';

        switch (directionName)
        {
            case 'arrowLEFT':
                pressedPrefix = 'left press';
                confirmPrefix = 'left confirm';

            case 'arrowDOWN':
                pressedPrefix = 'down press';
                confirmPrefix = 'down confirm';

            case 'arrowUP':
                pressedPrefix = 'up press';
                confirmPrefix = 'up confirm';

            case 'arrowRIGHT':
                pressedPrefix = 'right press';
                confirmPrefix = 'right confirm';

            default:
                staticPrefix = 'arrowLEFT';
                pressedPrefix = 'left press';
                confirmPrefix = 'left confirm';
        }

        animation.addByPrefix('static', staticPrefix);
        animation.addByPrefix('pressed', pressedPrefix, 24, false);
        animation.addByPrefix('confirm', confirmPrefix, 24, false);
    }

    updateHitbox();

    if (lastAnim != null)
        playAnim(lastAnim, true);
}

    
public function playerPosition()
{
    var safeMania:Int = NoteInfo.normalizeMania(mania);
    var laneCount:Int = NoteInfo.getLaneCount(safeMania);

    // Must match the note spacing used in Note.hx.
    var laneSpacing:Float = NoteInfo.getSwagWidth(safeMania);
    var totalWidth:Float = laneSpacing * (laneCount - 1);

    x += (FlxG.width / 2) * player;
    x += (FlxG.width / 4) - (totalWidth / 2);
    x += laneSpacing * noteData;
}
    
    public function playConfirm( ):Void
    {
        this.playAnim( 'confirm', true );
        confirmHoldTimer = player == 1 ? -1 : 0;
    }

    override function update( elapsed:Float )
    {
        super.update( elapsed );

        centerOrigin( );

        if( confirmHoldTimer >= 0 )
        {
            confirmHoldTimer += elapsed;

            if( confirmHoldTimer >= CONFIRM_HOLD_TIME )
            {
                confirmHoldTimer = -1;
                playAnim( 'static' );
            }
        }
    }

    public function playAnim( anim:String, ?force:Bool = false )
    {
        animation.play( anim, force );
        if( animation.curAnim != null )
        {
            centerOffsets( );
            centerOrigin( );
        }
        if( useRGBShader )
            rgbShader.enabled = (animation.curAnim != null && animation.curAnim.name != 'static');
    }
}
