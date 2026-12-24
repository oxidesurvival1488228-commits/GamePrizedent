#if UNITY_EDITOR
using System;
using System.IO;
using UnityEditor;
using UnityEditor.Animations;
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
    /// Downloads are staged so interrupted transfers do not leave partial source assets.
    /// </summary>
    public static class QuaterniusCharacterInstaller
    {
        private const string SourceRoot =
            "https://raw.githubusercontent.com/zongjunlv/FPS/43d750b81ba3b86033656fa281e8a6d59f37609d/Assets/ThirdParty/Quaternius/UniversalBaseCharacters/";
        private const string TargetRoot = "Assets/ThirdParty/Quaternius/UniversalBaseCharacters/";
        private static readonly string[] Files =
        {
            "Models/Superhero_Male_FullBody.fbx",
            "Models/Superhero_Female_FullBody.fbx",
            "Animations/UAL1_Standard.fbx",
            "Animations/README.md",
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
        private static string pendingPath;

        [MenuItem("IRON MANDATE/Import CC0 Humanoid Characters")]
        public static void ImportCharacters()
        {
            if (request != null)
            {
                Debug.LogWarning("Character download is already running.");
                return;
            }

            current = 0;
            Directory.CreateDirectory(TargetRoot);
            EditorApplication.update += DownloadNext;
            Debug.Log("Downloading CC0 Quaternius humanoid models and texture maps.");
        }

        private static void DownloadNext()
        {
            try
            {
                if (request != null)
                {
                    if (!request.isDone)
                    {
                        EditorUtility.DisplayProgressBar(
                            "IRON MANDATE — Character import",
                            "Downloading " + Files[current],
                            (float)current / Files.Length);
                        return;
                    }

                    bool success = request.result == UnityWebRequest.Result.Success;
                    string error = request.error;
                    request.Dispose();
                    request = null;
                    if (!success)
                        throw new IOException("Download failed for " + Files[current] + ": " + error);

                    string finalPath = Path.GetFullPath(TargetRoot + Files[current]);
                    if (!File.Exists(pendingPath))
                        throw new FileNotFoundException("Download completed without an output file.", pendingPath);
                    if (File.Exists(finalPath))
                        File.Delete(finalPath);
                    File.Move(pendingPath, finalPath);
                    pendingPath = null;
                    current++;
                }

                if (current >= Files.Length)
                {
                    EditorApplication.update -= DownloadNext;
                    AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);
                    ConfigureModelsAndCreatePlayer();
                    Cleanup();
                    return;
                }

                string relative = Files[current];
                string fullPath = Path.GetFullPath(TargetRoot + relative);
                Directory.CreateDirectory(Path.GetDirectoryName(fullPath));
                pendingPath = fullPath + ".download";
                if (File.Exists(pendingPath))
                    File.Delete(pendingPath);

                request = UnityWebRequest.Get(GetSourceUrl(relative));
                request.downloadHandler = new DownloadHandlerFile(pendingPath);
                request.SendWebRequest();
                EditorUtility.DisplayProgressBar(
                    "IRON MANDATE — Character import",
                    "Starting " + relative,
                    (float)current / Files.Length);
            }
            catch (Exception exception)
            {
                Debug.LogException(exception);
                EditorUtility.DisplayDialog("IRON MANDATE — Import failed",
                    exception.Message, "OK");
                Cleanup();
            }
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
                if (importer == null)
                    throw new InvalidOperationException("FBX importer not found: " + modelPath);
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

            if (model.GetComponentInChildren<SkinnedMeshRenderer>(true) == null)
                throw new InvalidOperationException("The imported FBX contains no SkinnedMeshRenderer.");

            Avatar humanoidAvatar = null;
            foreach (UnityEngine.Object subAsset in AssetDatabase.LoadAllAssetsAtPath(
                TargetRoot + "Models/Superhero_Male_FullBody.fbx"))
            {
                if (subAsset is Avatar candidate && candidate.isValid)
                {
                    humanoidAvatar = candidate;
                    break;
                }
            }
            if (humanoidAvatar == null)
                throw new InvalidOperationException("The FBX does not contain a valid Humanoid Avatar.");

            AnimatorController locomotionController = ConfigureAnimationLibrary(humanoidAvatar);
            Material material = CreateCharacterMaterial();
            GameObject playerRoot = new GameObject("Player_President_Male");
            var characterController = playerRoot.AddComponent<CharacterController>();
            characterController.height = 1.8f;
            characterController.radius = 0.32f;
            characterController.center = new Vector3(0f, 0.9f, 0f);

            GameObject visual = (GameObject)PrefabUtility.InstantiatePrefab(model);
            if (visual == null)
            {
                UnityEngine.Object.DestroyImmediate(playerRoot);
                throw new InvalidOperationException("Could not instantiate the imported humanoid FBX.");
            }

            visual.name = "Quaternius_Humanoid_Visual";
            visual.transform.SetParent(playerRoot.transform, false);
            visual.transform.localPosition = Vector3.zero;
            visual.transform.localRotation = Quaternion.identity;
            foreach (Renderer renderer in visual.GetComponentsInChildren<Renderer>(true))
                renderer.sharedMaterial = material;

            Animator animator = visual.GetComponentInChildren<Animator>(true);
            if (animator == null)
                animator = visual.AddComponent<Animator>();
            animator.avatar = humanoidAvatar;
            animator.runtimeAnimatorController = locomotionController;
            animator.applyRootMotion = false;

            var pivot = new GameObject("CameraPivot").transform;
            pivot.SetParent(playerRoot.transform, false);
            pivot.localPosition = new Vector3(0f, 1.52f, 0f);
            var controller = playerRoot.AddComponent<ThirdPersonMobileController>();
            controller.SetCameraPivot(pivot);
            playerRoot.AddComponent<VehicleInteractionController>();

            const string prefabFolder = "Assets/Prefabs/Player";
            EnsureAssetFolder("Assets/Prefabs");
            EnsureAssetFolder(prefabFolder);
            PrefabUtility.SaveAsPrefabAsset(playerRoot, prefabFolder + "/Player_President_Male.prefab");
            UnityEngine.Object.DestroyImmediate(playerRoot);
            GameObject vehiclePrefab = CreatePresidentialVehiclePrefab();

            Scene scene = SceneManager.GetActiveScene();
            if (!scene.IsValid() || !scene.isLoaded ||
                !scene.path.Contains("CommunityCoreCity01"))
                throw new InvalidOperationException(
                    "First run IRON MANDATE → Install CC0 City Assets and keep the imported city scene open.");

            RemoveExistingPlayableObjects();
            GameObject playerPrefab = AssetDatabase.LoadAssetAtPath<GameObject>(
                prefabFolder + "/Player_President_Male.prefab");
            GameObject scenePlayer = (GameObject)PrefabUtility.InstantiatePrefab(playerPrefab);
            if (scenePlayer == null)
                throw new InvalidOperationException("Could not instantiate the saved player prefab.");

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

            GameObject sceneVehicle = (GameObject)PrefabUtility.InstantiatePrefab(vehiclePrefab);
            if (sceneVehicle == null)
                throw new InvalidOperationException("Could not instantiate the presidential vehicle prefab.");
            sceneVehicle.name = "Vehicle — Presidential SUV";
            sceneVehicle.transform.position = scenePlayer.transform.position + scenePlayer.transform.right * 2.5f;
            sceneVehicle.transform.rotation = scenePlayer.transform.rotation;

            string playablePath = "Assets/Scenes/Novograd_Playable.unity";
            Directory.CreateDirectory(Path.GetDirectoryName(playablePath));
            EditorSceneManager.SaveScene(scene, playablePath);
            EditorBuildSettings.scenes = new[]
            {
                new EditorBuildSettingsScene(playablePath, true)
            };
            PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.ironmandate.veloria");
            PlayerSettings.bundleVersion = "2.3.0";
            AssetDatabase.SaveAssets();

            Debug.Log("Imported humanoid FBX and created the player prefab and landscape playable scene.");
            EditorUtility.DisplayDialog(
                "IRON MANDATE",
                "Человеческая модель с Humanoid-скелетом импортирована. Созданы Player prefab и сцена Novograd_Playable.",
                "OK");
        }

        private static GameObject CreatePresidentialVehiclePrefab()
        {
            const string sourcePath =
                "Assets/ThirdParty/CommunityCoreCity01/Imported/City 01/Third Party/Kenney/City Kit (Cars)/Prefabs/suv-luxury.prefab";
            GameObject source = AssetDatabase.LoadAssetAtPath<GameObject>(sourcePath);
            if (source == null)
                throw new InvalidOperationException(
                    "The authored Kenney luxury SUV prefab is missing: " + sourcePath);

            var root = new GameObject("Vehicle_Presidential_SUV");
            GameObject visual = (GameObject)PrefabUtility.InstantiatePrefab(source);
            if (visual == null)
            {
                UnityEngine.Object.DestroyImmediate(root);
                throw new InvalidOperationException("Could not instantiate the authored luxury SUV model.");
            }

            visual.name = "Kenney_Luxury_SUV_Visual";
            visual.transform.SetParent(root.transform, false);

            Renderer[] renderers = visual.GetComponentsInChildren<Renderer>(true);
            if (renderers.Length == 0)
            {
                UnityEngine.Object.DestroyImmediate(root);
                throw new InvalidOperationException("The luxury SUV prefab has no visible mesh renderers.");
            }

            Bounds bounds = renderers[0].bounds;
            for (int i = 1; i < renderers.Length; i++)
                bounds.Encapsulate(renderers[i].bounds);

            var collider = root.AddComponent<BoxCollider>();
            collider.center = bounds.center;
            collider.size = bounds.size * 0.94f;

            root.AddComponent<Rigidbody>();
            var seat = new GameObject("DriverSeatAnchor").transform;
            seat.SetParent(root.transform, false);
            seat.localPosition = new Vector3(-0.38f, 0.92f, 0.12f);
            var camera = new GameObject("VehicleCameraAnchor").transform;
            camera.SetParent(root.transform, false);
            camera.localPosition = new Vector3(0f, 1.38f, 0.15f);

            VehicleController vehicleController = root.AddComponent<VehicleController>();
            vehicleController.Configure(seat, camera);

            const string folder = "Assets/Prefabs/Vehicles";
            EnsureAssetFolder("Assets/Prefabs");
            EnsureAssetFolder(folder);
            const string prefabPath = folder + "/Vehicle_Presidential_SUV.prefab";
            GameObject saved = PrefabUtility.SaveAsPrefabAsset(root, prefabPath);
            UnityEngine.Object.DestroyImmediate(root);
            if (saved == null)
                throw new InvalidOperationException("Could not save the presidential SUV prefab.");
            return AssetDatabase.LoadAssetAtPath<GameObject>(prefabPath);
        }

        private static void RemoveExistingPlayableObjects()
        {
            foreach (string objectName in new[]
            {
                "Player — Президент",
                "Main Camera — Third Person",
                "Landscape Mobile HUD",
                "Vehicle — Presidential SUV"
            })
            {
                GameObject existing = GameObject.Find(objectName);
                if (existing != null)
                    UnityEngine.Object.DestroyImmediate(existing);
            }
        }

        private static Material CreateCharacterMaterial()
        {
            const string texturePath = TargetRoot + "Textures/T_Superhero_Male_Ligh.png";
            Texture2D albedo = AssetDatabase.LoadAssetAtPath<Texture2D>(texturePath);
            if (albedo == null)
                throw new InvalidOperationException("Character albedo texture is missing: " + texturePath);

            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null)
                throw new InvalidOperationException("URP/Lit shader was not found. Import the city URP assets first.");

            var material = new Material(shader) { name = "M_Quaternius_President" };
            if (material.HasProperty("_BaseMap")) material.SetTexture("_BaseMap", albedo);
            if (material.HasProperty("_MainTex")) material.SetTexture("_MainTex", albedo);
            if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", 0.28f);

            Texture2D normal = AssetDatabase.LoadAssetAtPath<Texture2D>(
                TargetRoot + "Textures/T_Superhero_Male_Normal.png");
            if (normal != null && material.HasProperty("_BumpMap"))
            {
                material.SetTexture("_BumpMap", normal);
                material.EnableKeyword("_NORMALMAP");
            }

            const string materialFolder = "Assets/Materials/Characters";
            const string materialPath = materialFolder + "/M_Quaternius_President.mat";
            EnsureAssetFolder("Assets/Materials");
            EnsureAssetFolder(materialFolder);
            Material existing = AssetDatabase.LoadAssetAtPath<Material>(materialPath);
            if (existing != null)
            {
                EditorUtility.CopySerialized(material, existing);
                UnityEngine.Object.DestroyImmediate(material);
                EditorUtility.SetDirty(existing);
                return existing;
            }

            AssetDatabase.CreateAsset(material, materialPath);
            return material;
        }

        private static void EnsureAssetFolder(string assetPath)
        {
            if (AssetDatabase.IsValidFolder(assetPath))
                return;

            string parent = Path.GetDirectoryName(assetPath).Replace("\\", "/");
            string folderName = Path.GetFileName(assetPath);
            if (!AssetDatabase.IsValidFolder(parent))
                throw new DirectoryNotFoundException("Asset folder parent does not exist: " + parent);
            AssetDatabase.CreateFolder(parent, folderName);
        }

        private static string GetSourceUrl(string relativePath)
        {
            if (relativePath == "Animations/UAL1_Standard.fbx")
                return "https://raw.githubusercontent.com/guillaumeblanc/ozz-animation/744eb9d99f606eda849acb0b1204f7a3dc20bca1/media/fbx/quaternius/ual.fbx";
            if (relativePath == "Animations/README.md")
                return "https://raw.githubusercontent.com/guillaumeblanc/ozz-animation/744eb9d99f606eda849acb0b1204f7a3dc20bca1/media/fbx/quaternius/README.md";
            return SourceRoot + relativePath.Replace(" ", "%20");
        }

        private static AnimatorController ConfigureAnimationLibrary(Avatar targetAvatar)
        {
            const string animationPath = TargetRoot + "Animations/UAL1_Standard.fbx";
            var importer = AssetImporter.GetAtPath(animationPath) as ModelImporter;
            if (importer == null)
                throw new InvalidOperationException("Quaternius animation FBX importer was not found.");

            importer.animationType = ModelImporterAnimationType.Human;
            importer.avatarSetup = ModelImporterAvatarSetup.CopyFromOther;
            importer.sourceAvatar = targetAvatar;
            importer.importAnimation = true;
            ModelImporterClipAnimation[] clips = importer.defaultClipAnimations;
            foreach (ModelImporterClipAnimation clip in clips)
            {
                string name = clip.name.ToLowerInvariant();
                if (name.Contains("idle") || name.Contains("walk") ||
                    name.Contains("sprint") || name.Contains("jog"))
                    clip.loopTime = true;
            }
            importer.clipAnimations = clips;
            importer.SaveAndReimport();

            AnimationClip idle = FindAnimationClip(animationPath, "Idle_Loop");
            AnimationClip walk = FindAnimationClip(animationPath, "Walk_Loop");
            AnimationClip sprint = FindAnimationClip(animationPath, "Sprint_Loop");
            if (idle == null || walk == null || sprint == null)
            {
                string found = string.Join(", ", Array.ConvertAll(
                    AssetDatabase.LoadAllAssetsAtPath(animationPath),
                    item => item is AnimationClip ? item.name : null));
                throw new InvalidOperationException(
                    "Required Quaternius locomotion clips were not found. Imported clips: " + found);
            }

            const string folder = "Assets/Animations/Characters";
            EnsureAssetFolder("Assets/Animations");
            EnsureAssetFolder(folder);
            const string controllerPath = folder + "/AC_President_Locomotion.controller";
            if (AssetDatabase.LoadAssetAtPath<AnimatorController>(controllerPath) != null)
                AssetDatabase.DeleteAsset(controllerPath);

            AnimatorController controller =
                AnimatorController.CreateAnimatorControllerAtPath(controllerPath);
            controller.AddParameter("Speed", AnimatorControllerParameterType.Float);

            var tree = new BlendTree
            {
                name = "President Locomotion",
                blendType = BlendTreeType.Simple1D,
                blendParameter = "Speed",
                useAutomaticThresholds = false
            };
            tree.AddChild(idle, 0f);
            tree.AddChild(walk, 0.5f);
            tree.AddChild(sprint, 1f);
            AssetDatabase.AddObjectToAsset(tree, controller);

            AnimatorState state = controller.layers[0].stateMachine.AddState("Locomotion");
            state.motion = tree;
            controller.layers[0].stateMachine.defaultState = state;
            EditorUtility.SetDirty(controller);
            AssetDatabase.SaveAssets();
            return controller;
        }

        private static AnimationClip FindAnimationClip(string assetPath, string token)
        {
            foreach (UnityEngine.Object asset in AssetDatabase.LoadAllAssetsAtPath(assetPath))
            {
                if (asset is AnimationClip clip &&
                    clip.name.IndexOf(token, StringComparison.OrdinalIgnoreCase) >= 0)
                    return clip;
            }
            return null;
        }

        private static void ConfigureNormalMap(string path)
        {
            var importer = AssetImporter.GetAtPath(path) as TextureImporter;
            if (importer == null)
                throw new InvalidOperationException("Normal map texture is missing: " + path);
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
            if (!string.IsNullOrEmpty(pendingPath) && File.Exists(pendingPath))
                File.Delete(pendingPath);
            pendingPath = null;
            EditorUtility.ClearProgressBar();
        }
    }
}
#endif
