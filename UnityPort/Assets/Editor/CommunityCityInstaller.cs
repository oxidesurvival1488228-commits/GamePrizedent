#if UNITY_EDITOR
using System;
using System.IO;
using System.IO.Compression;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Networking;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace IronMandate.Editor
{
    /// <summary>
    /// Imports a complete CC0 city environment with real FBX meshes, prefabs,
    /// textures and authored scenes. No procedural primitive geometry is used.
    /// </summary>
    public static class CommunityCityInstaller
    {
        private const string ArchiveUrl =
            "https://codeload.github.com/lucrybpin/unity-community-core-city-01/zip/0116d89cb4d4986a7d5a9ea4fce354cda78fcd09";
        private const string Destination = "Assets/ThirdParty/CommunityCoreCity01/Imported";
        private const string SceneRelativePath = "City - 01 - Day.unity";

        private static UnityWebRequest request;
        private static string zipPath;
        private static string extractPath;

        [MenuItem("IRON MANDATE/Install CC0 City Assets (90 MB)")]
        public static void Install()
        {
            if (request != null)
            {
                Debug.LogWarning("City asset installation is already running.");
                return;
            }

            string library = Path.GetFullPath("Library/IronMandateCityImport");
            Directory.CreateDirectory(library);
            zipPath = Path.Combine(library, "community-city.zip");
            extractPath = Path.Combine(library, "extracted");

            request = UnityWebRequest.Get(ArchiveUrl);
            request.downloadHandler = new DownloadHandlerFile(zipPath);
            request.SendWebRequest();
            EditorApplication.update += PollDownload;
            Debug.Log("Downloading the CC0 city environment. The archive is approximately 90 MB.");
        }

        private static void PollDownload()
        {
            if (request == null)
                return;
            if (!request.isDone)
            {
                EditorUtility.DisplayProgressBar(
                    "IRON MANDATE — City import",
                    "Downloading authored city assets",
                    request.downloadProgress * 0.65f);
                return;
            }

            EditorApplication.update -= PollDownload;
            EditorUtility.DisplayProgressBar(
                "IRON MANDATE — City import",
                "Extracting and importing authored city assets", 0.7f);
            try
            {
                if (request.result != UnityWebRequest.Result.Success)
                    throw new Exception(request.error);

                if (Directory.Exists(extractPath))
                    Directory.Delete(extractPath, true);
                Directory.CreateDirectory(extractPath);

                ZipFile.ExtractToDirectory(zipPath, extractPath, true);
                string sourceRoot = FindAssetsRoot(extractPath);
                if (Directory.Exists(Destination))
                    Directory.Delete(Destination, true);

                CopyDirectory(sourceRoot, Destination);
                AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);
                ConfigureMobileUrp();

                string scenePath = Destination + "/" + SceneRelativePath;
                if (!File.Exists(scenePath))
                    throw new FileNotFoundException("The authored day scene was not found.", scenePath);

                EditorBuildSettings.scenes = new[]
                {
                    new EditorBuildSettingsScene(scenePath, true)
                };

                PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
                PlayerSettings.allowedAutorotateToPortrait = false;
                PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
                PlayerSettings.allowedAutorotateToLandscapeLeft = true;
                PlayerSettings.allowedAutorotateToLandscapeRight = true;
                PlayerSettings.productName = "IRON MANDATE";
                PlayerSettings.bundleVersion = "2.3.0";
                PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.ironmandate.veloria");
                PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
                PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel25;
                PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);

                EditorSceneManager.OpenScene(scenePath, OpenSceneMode.Single);
                Debug.Log("CC0 city environment imported. Novograd now uses authored meshes, prefabs and textures.");
                EditorUtility.DisplayDialog(
                    "IRON MANDATE",
                    "Городской набор импортирован. Открыта сцена Novograd (City Day).\n\n" +
                    "В сцене используются настоящие FBX-модели, префабы и текстуры. " +
                    "Персонаж и его анимации подключаются отдельным этапом.",
                    "Отлично");
            }
            catch (Exception ex)
            {
                Debug.LogError("City asset import failed: " + ex);
                EditorUtility.DisplayDialog("IRON MANDATE — Import failed", ex.Message, "OK");
            }
            finally
            {
                request.Dispose();
                request = null;
                EditorUtility.ClearProgressBar();
            }
        }

        private static void ConfigureMobileUrp()
        {
            string pipelinePath = Destination + "/Settings/PC_RPAsset.asset";
            var pipeline = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(pipelinePath);
            if (pipeline == null)
            {
                Debug.LogWarning("URP asset not found in imported city pack; keeping project render pipeline.");
                return;
            }

            pipeline.renderScale = 0.85f;
            pipeline.msaaSampleCount = 2;
            pipeline.shadowDistance = 48f;
            pipeline.mainLightShadowmapResolution = 1024;
            GraphicsSettings.defaultRenderPipeline = pipeline;
            QualitySettings.renderPipeline = pipeline;
            QualitySettings.shadowDistance = 48f;
            QualitySettings.shadowResolution = ShadowResolution.Medium;
            QualitySettings.antiAliasing = 2;
            EditorUtility.SetDirty(pipeline);
            AssetDatabase.SaveAssets();
        }

        private static string FindAssetsRoot(string root)
        {
            string[] matches = Directory.GetDirectories(root, "Assets", SearchOption.AllDirectories);
            foreach (string candidate in matches)
            {
                if (File.Exists(Path.Combine(candidate, SceneRelativePath)))
                    return candidate;
            }
            throw new DirectoryNotFoundException("Could not locate the authored City Day scene in the downloaded archive.");
        }

        private static void CopyDirectory(string source, string destination)
        {
            Directory.CreateDirectory(destination);
            foreach (string file in Directory.GetFiles(source))
            {
                string target = Path.Combine(destination, Path.GetFileName(file));
                File.Copy(file, target, true);
            }
            foreach (string directory in Directory.GetDirectories(source))
            {
                string target = Path.Combine(destination, Path.GetFileName(directory));
                CopyDirectory(directory, target);
            }
        }
    }
}
#endif
