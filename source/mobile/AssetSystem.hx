package mobile;

import haxe.io.Path;
import sys.FileSystem;

class AssetSystem
{
    public static var externalStorage:Bool = false;

    /**
     * External base-game asset directory.
     * Main.hx sets the working directory to the app's external files directory.
     */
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
