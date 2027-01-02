package mobile;

import haxe.crypto.Sha1;
import haxe.io.Bytes;
import haxe.io.Path;
import haxe.Json;
import lime.net.HTTPRequest;
import openfl.utils.Assets;
import sys.FileSystem;
import sys.io.File;

typedef AssetDownloadProgress = Int->Int->String->Void;
typedef AssetDownloadComplete = Void->Void;
typedef AssetDownloadError = String->Void;

class AssetDownloader
{
    static var files:Array<Dynamic> = [];
    static var commit:String = "";

    static var currentIndex:Int = 0;
    static var currentAttempt:Int = 0;
    static var maxAttempts:Int = 3;

    static var running:Bool = false;

    static var progressCallback:AssetDownloadProgress;
    static var completeCallback:AssetDownloadComplete;
    static var errorCallback:AssetDownloadError;

    public static function start(
        onProgress:AssetDownloadProgress,
        onComplete:AssetDownloadComplete,
        onError:AssetDownloadError
    ):Void
    {
        if (running)
        {
            if (onError != null)
                onError("Asset downloader is already running.");
            return;
        }

        progressCallback = onProgress;
        completeCallback = onComplete;
        errorCallback = onError;

        currentIndex = 0;
        currentAttempt = 0;

        try
        {
            loadManifest();

            AssetSystem.initializeExternalStorage();

            running = true;

            downloadNext();
        }
        catch (e:Dynamic)
        {
            fail(Std.string(e));
        }
    }

    static function loadManifest():Void
    {
        var manifestText =
            Assets.getText("assets/base_game_manifest.json");

        if (manifestText == null || manifestText.length == 0)
            throw "Base-game manifest is missing or empty.";

        var manifest:Dynamic = Json.parse(manifestText);

        commit = Reflect.field(manifest, "commit");

        if (!isValidSha1(commit))
            throw "Invalid base-game commit in manifest.";

        files = cast Reflect.field(manifest, "files");

        if (files == null || files.length == 0)
            throw "Manifest contains no asset files.";

        for (entry in files)
        {
            var path:String = Reflect.field(entry, "path");
            var size:Dynamic = Reflect.field(entry, "size");
            var sha1:String = Reflect.field(entry, "sha1");

            if (path == null || sha1 == null || size == null)
                throw "Manifest contains an incomplete file entry.";

            validateRelativePath(path);

            var parsedSize = Std.parseInt(Std.string(size));

            if (parsedSize == null || parsedSize < 0)
                throw "Invalid file size in manifest: " + path;
            
            if (!isValidSha1(sha1))
                throw "Invalid SHA-1 in manifest: " + path;
        }
    }

    static function downloadNext():Void
{
    if (!running)
        return;

    while (currentIndex < files.length)
    {
        var entry = files[currentIndex];

        var relativePath:String =
            Reflect.field(entry, "path");

        var expectedSize:Int =
            Std.parseInt(
                Std.string(Reflect.field(entry, "size"))
            );

        var expectedHash:String =
            Reflect.field(entry, "sha1");

        var destination =
            AssetSystem.getExternalAssetPath(relativePath);

                try
        {
            var partPath = destination + ".part";

            if (FileSystem.exists(partPath))
            {
                if (FileSystem.isDirectory(partPath))
                    throw "Temporary file path is a directory.";

                FileSystem.deleteFile(partPath);
            }

            ensureDirectory(Path.directory(destination));

            if (FileSystem.exists(destination))
            {
                if (FileSystem.isDirectory(destination))
                    throw "Expected a file but found a directory.";

                if (verifyFile(
                    destination,
                    expectedSize,
                    expectedHash
                ))
                {
                    reportProgress(relativePath);

                    currentIndex++;
                    currentAttempt = 0;

                    continue;
                }

                FileSystem.deleteFile(destination);
            }

            downloadFile(
                relativePath,
                destination,
                expectedSize,
                expectedHash
            );

            return;
        }
        catch (e:Dynamic)
        {
            retryOrFail(relativePath, Std.string(e));
            return;
        }
    }

    finish();
}

    static function downloadFile(
        relativePath:String,
        destination:String,
        expectedSize:Int,
        expectedHash:String
    ):Void
    {
        var encodedPath = encodePath(relativePath);

        var url =
            "https://raw.githubusercontent.com/"
            + "ShadowMario/FNF-PsychEngine/"
            + commit
            + "/assets/base_game/"
            + encodedPath;

        var request = new HTTPRequest<Bytes>(url);

        request.timeout = 60000;

        var future = request.load();

        future.onComplete(function(bytes:Bytes)
        {
            if (!running)
                return;

            try
            {
                if (bytes == null)
                    throw "Server returned an empty response.";

                if (bytes.length != expectedSize)
                    throw "Downloaded file has an incorrect size.";

                if (gitBlobHash(bytes) != expectedHash)
                    throw "Downloaded file failed SHA-1 verification.";

                var partPath = destination + ".part";

                if (FileSystem.exists(partPath))
                    FileSystem.deleteFile(partPath);

                File.saveBytes(partPath, bytes);

                if (!FileSystem.exists(partPath))
                    throw "Temporary file was not created.";

                if (FileSystem.isDirectory(partPath))
                    throw "Temporary path is a directory.";

                if (FileSystem.stat(partPath).size != expectedSize)
                    throw "Temporary file has an incorrect size.";

                if (FileSystem.exists(destination))
                    FileSystem.deleteFile(destination);

                FileSystem.rename(partPath, destination);

                reportProgress(relativePath);

                currentIndex++;
                currentAttempt = 0;

                downloadNext();
            }
            catch (e:Dynamic)
            {
                retryOrFail(relativePath, Std.string(e));
            }
        });

        future.onError(function(error:Dynamic)
        {
            if (!running)
                return;

            retryOrFail(relativePath, Std.string(error));
        });
    }

    static function retryOrFail(
    relativePath:String,
    reason:String
):Void
{
    var destination =
        AssetSystem.getExternalAssetPath(relativePath);

    var partPath = destination + ".part";

    try
    {
        if (FileSystem.exists(partPath))
            FileSystem.deleteFile(partPath);
    }
    catch (e:Dynamic)
    {
        trace("Could not clean temporary file: " + e);
    }

    currentAttempt++;

    if (currentAttempt < maxAttempts)
    {
        trace(
            "Retrying asset "
            + relativePath
            + " ("
            + (currentAttempt + 1)
            + "/"
            + maxAttempts
            + "): "
            + reason
        );

        downloadNext();
        return;
    }

    fail(
        "Failed to download "
        + relativePath
        + " after "
        + maxAttempts
        + " attempts: "
        + reason
    );
}

    static function verifyFile(
        path:String,
        expectedSize:Int,
        expectedHash:String
    ):Bool
    {
        if (!FileSystem.exists(path) || FileSystem.isDirectory(path))
            return false;

        var bytes = File.getBytes(path);

        if (bytes.length != expectedSize)
            return false;

        return gitBlobHash(bytes) == expectedHash;
    }

    static function gitBlobHash(bytes:Bytes):String
    {
        var header = Bytes.ofString("blob " + bytes.length);

        var combined = new haxe.io.BytesBuffer();
        combined.add(header);
        combined.addByte(0);
        combined.add(bytes);

        return Sha1.make(combined.getBytes()).toHex();
    }

    static function validateRelativePath(path:String):Void
{
    if (path == null || path == "")
        throw "Asset path is empty.";

    if (StringTools.contains(path, "\\"))
        throw "Asset path contains an invalid separator: " + path;

    if (StringTools.startsWith(path, "/"))
        throw "Asset path cannot be absolute: " + path;

    var segments = path.split("/");

    for (segment in segments)
    {
        if (segment == "" || segment == "." || segment == "..")
            throw "Unsafe asset path: " + path;
    }
}

    static function isValidSha1(value:String):Bool
{
    if (value == null || value.length != 40)
        return false;

    for (i in 0...value.length)
    {
        var code = value.charCodeAt(i);

        var isNumber = code >= 48 && code <= 57;
        var isLowercase = code >= 97 && code <= 102;
        var isUppercase = code >= 65 && code <= 70;

        if (!isNumber && !isLowercase && !isUppercase)
            return false;
    }

    return true;
}

    static function encodePath(path:String):String
    {
        var segments = path.split("/");

        for (i in 0...segments.length)
        {
            segments[i] = StringTools.urlEncode(segments[i]);
            segments[i] = StringTools.replace(
                segments[i],
                "+",
                "%20"
            );
        }

        return segments.join("/");
    }

    static function ensureDirectory(path:String):Void
    {
        if (path == null || path == "" || path == ".")
            return;

        if (FileSystem.exists(path))
        {
            if (!FileSystem.isDirectory(path))
                throw "Expected a directory: " + path;

            return;
        }

        var parent = Path.directory(path);

        if (parent == path)
            throw "Cannot create directory: " + path;

        ensureDirectory(parent);
        FileSystem.createDirectory(path);
    }

    static function reportProgress(relativePath:String):Void
    {
        if (progressCallback != null)
        {
            progressCallback(
                currentIndex + 1,
                files.length,
                relativePath
            );
        }
    }

    static function finish():Void
    {
        running = false;

        trace("All base-game assets are ready.");

        if (completeCallback != null)
            completeCallback();
    }

    static function fail(message:String):Void
    {
        running = false;

        trace("Asset download failed: " + message);

        if (errorCallback != null)
            errorCallback(message);
    }
}

