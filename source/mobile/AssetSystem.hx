package mobile;

import haxe.io.Path;
import sys.FileSystem;
import openfl.utils.Assets;

class AssetSystem
{
    public static var externalStorage:Bool = false;

    /**
     * External base-game asset directory.
     * Main.hx sets the working directory to the app's external files directory.
     */

    public static function initializeExternalStorage():Void
{
    var root = Path.normalize(getExternalAssetRoot());

    ensureDirectory(root);

    trace("External asset directory ready: " + root);
}

static function ensureDirectory(path:String):Void
{
    if (FileSystem.exists(path))
    {
        if (!FileSystem.isDirectory(path))
            throw "Path exists but is not a directory: " + path;

        return;
    }

    var parent = Path.directory(path);

    if (parent == null || parent == "" || parent == path)
        throw "Cannot create directory: " + path;

    ensureDirectory(parent);
    FileSystem.createDirectory(path);
}
    
    public static function getExternalAssetRoot():String
    {
        return Path.join([
            Sys.getCwd(),
            ".threngine",
            "files",
            "assets"
        ]);
    }

    /**
     * Returns the external path for a base-game asset.
     */
    public static function getExternalAssetPath(relativePath:String):String
    {
        var cleanPath = normalize(relativePath);

        return Path.join([
            getExternalAssetRoot(),
            cleanPath
        ]);
    }

    /**
     * Checks whether an external asset exists.
     */
    public static function externalAssetExists(relativePath:String):Bool
    {
        var path = getExternalAssetPath(relativePath);

        return FileSystem.exists(path)
            && !FileSystem.isDirectory(path);
    }

    
    static var manifestLoaded:Bool = false;
    static var manifestPaths:Map<String, Bool> = new Map();

    /**
     * Load the packaged manifest and remember its base-game paths.
     */
    public static function isBaseGameAsset(relativePath:String):Bool
    {
        if (!manifestLoaded)
        {
            manifestLoaded = true;

            try
            {
                var manifest:Dynamic = haxe.Json.parse(
                    Assets.getText("assets/base_game_manifest.json")
                );

                var files:Array<Dynamic> =
                    cast Reflect.field(manifest, "files");

                if (files != null)
                {
                    for (entry in files)
                    {
                        var path:String = Reflect.field(entry, "path");

                        if (path != null)
                            manifestPaths.set(normalize(path), true);
                    }
                }
            }
            catch (e:Dynamic)
            {
                trace("Asset manifest loading failed: " + e);
            }
        }

        try
        {
            return manifestPaths.exists(normalize(relativePath));
        }
        catch (e:Dynamic)
        {
            return false;
        }
    }

    /**
     * Resolve an external file only if it belongs to the base-game manifest.
     */
    public static function resolveExternalAssetPath(relativePath:String):String
    {
        if (!externalStorage || !isBaseGameAsset(relativePath))
            return null;

        if (!externalAssetExists(relativePath))
            return null;

        return getExternalAssetPath(relativePath);
    }


    /**
     * Normalize and reject unsafe relative paths.
     */
    static function normalize(path:String):String
    {
        var clean = StringTools.replace(path, "\\", "/");

        while (StringTools.startsWith(clean, "/"))
            clean = clean.substr(1);

        if (clean == "" || clean.split("/").indexOf("..") != -1)
            throw "Invalid asset path: " + path;

        return clean;
    }
}
