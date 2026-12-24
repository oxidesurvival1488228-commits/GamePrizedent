#if UNITY_EDITOR
using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Networking;
using UnityEngine.SceneManagement;
using IronMandate.Player;
using IronMandate.UI;

namespace IronMandate.Editor
{
    /// <summary>
    /// Imports CC0 Quaternius humanoid FBX assets and creates a real skinned player prefab.
    /// No primitive visual meshes are generated.
    /// </summary>
    public static class QuaterniusCharacterInstaller
    {
        private const string SourceRoot =
            "https://raw.githubusercontent.com/zongjunlv/FPS/main/Assets/ThirdParty/Quaternius/UniversalBaseCharacters/";
        private const string TargetRoot = "Assets/ThirdParty/Quaternius/UniversalBaseCharacters/";
        private static readonly string[] Files =
        {
            "Models/Superhero_Male_FullBody.fbx",
            "Models/Superhero_Female_FullBody.fbx",
            "Textures/T_Eye_Brown.png",
            "Textures/T_Eye_Normal.png",
            "Textures/T_Superhero_Female_Dark_BaseColor.png",
            "Textures/T_Superhero_Female_Normal.png",
            "Textures/T_Superhero_Female_Roughness.png",
            "Textures/T_Superhero_Male_Dark.png",
            "Textures/T_Superhero_Male_Ligh.png",
            "Textures/T_Superhero_Male_Normal.png",
            "Textures/T_Superhero_Male_Roughness.png",
            "License/License_Standard.txt",
            "SOURCE.md"
        };

        private static int current;
        private static UnityWebRequest request;

        [MenuItem("IRON MANDATE/Import CC0 Humanoid Characters")]
        public static void ImportCharacters()
        {
            if (request != null)
            {
                Debug.LogWarning("Character download is already running.");
                return;
            }

            current = 0;
            EditorApplication.update += DownloadNext;
            Debug.Log("Downloading CC0 Quaternius humanoid models and texture maps.");
        }

        private static void DownloadNext()
        {
            if (request != null)
            {
                if (!request.isDone) return;

                if (request.result != UnityWebRequest.Result.Success)
                {
                    Debug.LogError("Character asset download failed: " + request.error);
                    Cleanup();
                    return;
                }

                request.Dispose();
                request = null;
                current++;
            }

            if (current >= Files.Length)
            {
                EditorApplication.update -= DownloadNext;
                AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);
                ConfigureModelsAndCreatePlayer();
                return;
            }

            string relative = Files[current];
            string fullPath = Path.GetFullPath(TargetRoot + relative);
            Directory.CreateDirectory(Path.GetDirectoryName(fullPath));
            request = UnityWebRequest.Get(SourceRoot + relative.Replace(" ", "%20"));
            request.downloadHandler = new DownloadHandlerFile(fullPath);
            request.SendWebRequest();
        }

        private static void ConfigureModelsAndCreatePlayer()
        {
            foreach (string modelPath in new[]
            {
                TargetRoot + "Models/Superhero_Male_FullBody.fbx",
                TargetRoot + "Models/Superhero_Female_FullBody.fbx"
            })
            {
                var importer = AssetImporter.GetAtPath(modelPath) as ModelImporter;
                if (importer == null) continue;
                importer.animationType = ModelImporterAnimationType.Human;
                importer.avatarSetup = ModelImporterAvatarSetup.CreateFromThisModel;
                importer.importMaterials = false;
                importer.SaveAndReimport();
            }

            ConfigureNormalMap(TargetRoot + "Textures/T_Superhero_Male_Normal.png");
            ConfigureNormalMap(TargetRoot + "Textures/T_Superhero_Female_Normal.png");
            AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

            GameObject model = AssetDatabase.LoadAssetAtPath<GameObject>(
                TargetRoot + "Models/Superhero_Male_FullBody.fbx");
            if (model == null)
                throw new InvalidOperationException("The humanoid FBX model could not be imported.");

            Material material = CreateCharacterMaterial();
            GameObject playerRoot = new GameObject("Player_President_Male");
            var characterController = playerRoot.AddComponent<CharacterController>();
            characterController.height = 1.8f;
            characterController.radius = 0.32f;
            characterController.center = new Vector3(0f, 0.9f, 0f);

            GameObject visual = (GameObject)PrefabUtility.InstantiatePrefab(model);
            visual.name = "Quaternius_Humanoid_Visual";
            visual.transform.SetParent(playerRoot.transform, false);
            visual.transform.localPosition = Vector3.zero;
            visual.transform.localRotation = Quaternion.identity;
            foreach (Renderer renderer in visual.GetComponentsInChildren<Renderer>(true))
                renderer.sharedMaterial = material;

            Animator animator = visual.GetComponentInChildren<Animator>();
            if (animator != null) animator.applyRootMotion = false;

            var pivot = new GameObject("CameraPivot").transform;
            pivot.SetParent(playerRoot.transform, false);
            pivot.localPosition = new Vector3(0f, 1.52f, 0f);
            var controller = playerRoot.AddComponent<ThirdPersonMobileController>();
            controller.SetCameraPivot(pivot);

            string prefabFolder = "Assets/Prefabs/Player";
            Directory.CreateDirectory(prefabFolder);
            PrefabUtility.SaveAsPrefabAsset(playerRoot, prefabFolder + "/Player_President_Male.prefab");
            UnityEngine.Object.DestroyImmediate(playerRoot);

            var scene = SceneManager.GetActiveScene();
            if (!scene.IsValid() || !scene.isLoaded ||
                !scene.path.Contains("CommunityCoreCity01"))
                throw new InvalidOperationException(
                    "First run IRON MANDATE → Install CC0 City Assets and keep the imported city scene open.");

            GameObject scenePlayer = (GameObject)PrefabUtility.InstantiatePrefab(
                AssetDatabase.LoadAssetAtPath<GameObject>(prefabFolder + "/Player_President_Male.prefab"));
            scenePlayer.name = "Player — Президент";
            scenePlayer.transform.position = new Vector3(0f, 0.05f, 0f);

            foreach (Camera existingCamera in UnityEngine.Object.FindObjectsByType<Camera>(FindObjectsSortMode.None))
                existingCamera.enabled = false;
            foreach (AudioListener existingListener in UnityEngine.Object.FindObjectsByType<AudioListener>(FindObjectsSortMode.None))
                existingListener.enabled = false;

            var cameraObject = new GameObject("Main Camera — Third Person");
            cameraObject.tag = "MainCamera";
            cameraObject.AddComponent<Camera>().fieldOfView = 62f;
            cameraObject.AddComponent<AudioListener>();
            var rig = cameraObject.AddComponent<ThirdPersonCameraRig>();
            rig.target = scenePlayer.transform.Find("CameraPivot");

            var hud = new GameObject("Landscape Mobile HUD");
            hud.AddComponent<LandscapeMobileHUD>();

            string playablePath = "Assets/Scenes/Novograd_Playable.unity";
            Directory.CreateDirectory(Path.GetDirectoryName(playablePath));
            EditorSceneManager.SaveScene(scene, playablePath);
            EditorBuildSettings.scenes = new[]
            {
                new EditorBuildSettingsScene(playablePath, true)
            };
            AssetDatabase.SaveAssets();
            Debug.Log("Imported humanoid FBX and created the player prefab and landscape playable scene.");
            EditorUtility.DisplayDialog(
                "IRON MANDATE",
                "Человеческая модель с Humanoid-скелетом импортирована. Созданы Player prefab и сцена Novograd_Playable.",
                "OK");
        }

        private static Material CreateCharacterMaterial()
        {
            const string texturePath = TargetRoot + "Textures/T_Superhero_Male_Ligh.png";
            Texture2D albedo = AssetDatabase.LoadAssetAtPath<Texture2D>(texturePath);
            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null) shader = Shader.Find("Standard");
            var material = new Material(shader);
            material.name = "M_Quaternius_President";
            if (material.HasProperty("_BaseMap")) material.SetTexture("_BaseMap", albedo);
            if (material.HasProperty("_MainTex")) material.SetTexture("_MainTex", albedo);
            material.SetFloat("_Smoothness", 0.28f);

            Texture2D normal = AssetDatabase.LoadAssetAtPath<Texture2D>(
                TargetRoot + "Textures/T_Superhero_Male_Normal.png");
            if (normal != null)
            {
                if (material.HasProperty("_BumpMap")) material.SetTexture("_BumpMap", normal);
                material.EnableKeyword("_NORMALMAP");
            }

            const string materialFolder = "Assets/Materials/Characters";
            const string materialPath = materialFolder + "/M_Quaternius_President.mat";
            Directory.CreateDirectory(materialFolder);
            AssetDatabase.Refresh();
            if (AssetDatabase.LoadAssetAtPath<Material>(materialPath) != null)
                AssetDatabase.DeleteAsset(materialPath);
            AssetDatabase.CreateAsset(material, materialPath);
            return material;
        }

        private static void ConfigureNormalMap(string path)
        {
            var importer = AssetImporter.GetAtPath(path) as TextureImporter;
            if (importer == null) return;
            importer.textureType = TextureImporterType.NormalMap;
            importer.SaveAndReimport();
        }

        private static void Cleanup()
        {
            EditorApplication.update -= DownloadNext;
            if (request != null)
            {
                request.Dispose();
                request = null;
            }
        }
    }
}
#endif
