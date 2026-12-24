#if UNITY_EDITOR
using System;
using System.IO;
using System.Text;
using UnityEditor;
using UnityEditor.Animations;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;
using IronMandate.Player;
using IronMandate.UI;

namespace IronMandate.Editor
{
    /// <summary>
    /// Single source of truth for project readiness checks and reproducible Android builds.
    /// Run only after the city and character importers have completed in the Unity Editor.
    /// </summary>
    public static class UnityProjectPipeline
    {
        private const string PlayableScene = "Assets/Scenes/Novograd_Playable.unity";
        private const string PlayerPrefab = "Assets/Prefabs/Player/Player_President_Male.prefab";
        private const string VehiclePrefab = "Assets/Prefabs/Vehicles/Vehicle_Presidential_SUV.prefab";
        private const string CharacterModel = "Assets/ThirdParty/Quaternius/UniversalBaseCharacters/Models/Superhero_Male_FullBody.fbx";
        private const string CharacterMaterial = "Assets/Materials/Characters/M_Quaternius_President.mat";
        private const string AnimationLibrary = "Assets/ThirdParty/Quaternius/UniversalBaseCharacters/Animations/UAL1_Standard.fbx";
        private const string LocomotionController = "Assets/Animations/Characters/AC_President_Locomotion.controller";
        private static string OutputPath => Path.GetFullPath(Path.Combine(Application.dataPath, "..", "Builds", "Android", "IRON-MANDATE.apk"));
        private static string AuditReportPath => Path.GetFullPath(Path.Combine(Application.dataPath, "..", "Builds", "Reports", "project-audit.txt"));

        [MenuItem("IRON MANDATE/Quality/Run Project Audit")]
        public static void RunProjectAudit()
        {
            AuditResult result = AuditProject();
            string reportPath = WriteAuditReport(result);
            if (result.Errors == 0)
                EditorUtility.DisplayDialog("IRON MANDATE — Audit",
                    "Критических ошибок не найдено. Предупреждений: " + result.Warnings +
                    "\nОтчёт: " + reportPath, "OK");
            else
                EditorUtility.DisplayDialog("IRON MANDATE — Audit",
                    "Найдено ошибок: " + result.Errors + ", предупреждений: " + result.Warnings +
                    "\nСм. Console и отчёт: " + reportPath, "OK");
        }

        [MenuItem("IRON MANDATE/Quality/Build Android APK")]
        public static void BuildAndroid()
        {
            AuditResult audit = AuditProject();
            string reportPath = WriteAuditReport(audit);
            if (audit.Errors > 0)
                throw new BuildFailedException("IRON MANDATE audit failed with " +
                    audit.Errors + " error(s). See " + reportPath);

            if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Android, BuildTarget.Android))
                throw new BuildFailedException("Android Build Support is not installed in this Unity Editor.");
            if (EditorUserBuildSettings.activeBuildTarget != BuildTarget.Android &&
                !EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.Android, BuildTarget.Android))
                throw new BuildFailedException("Could not switch the active build target to Android.");

            EditorUserBuildSettings.buildAppBundle = false;
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);

            Directory.CreateDirectory(Path.GetDirectoryName(OutputPath));
            var options = new BuildPlayerOptions
            {
                scenes = GetEnabledScenes(),
                locationPathName = OutputPath,
                target = BuildTarget.Android,
                options = BuildOptions.None
            };

            BuildReport report = BuildPipeline.BuildPlayer(options);
            if (report.summary.result != BuildResult.Succeeded)
                throw new BuildFailedException("Android build failed: " + report.SummarizeErrors());

            Debug.Log("IRON MANDATE APK created: " + Path.GetFullPath(OutputPath) +
                " | Size: " + report.summary.totalSize + " bytes");
        }

        private static AuditResult AuditProject()
        {
            var result = new AuditResult();
            result.Check("Playable scene exists", AssetDatabase.LoadAssetAtPath<SceneAsset>(PlayableScene) != null, "Run the city and character importers first.");
            result.Check("Player prefab exists", AssetDatabase.LoadAssetAtPath<GameObject>(PlayerPrefab) != null,
                "Run IRON MANDATE → Import CC0 Humanoid Characters.");
            result.Check("Presidential SUV prefab exists",
                AssetDatabase.LoadAssetAtPath<GameObject>(VehiclePrefab) != null,
                "Run the character and vehicle importer after importing the city pack.");
            result.Check("Quaternius FBX exists", AssetDatabase.LoadAssetAtPath<GameObject>(CharacterModel) != null,
                "The humanoid FBX must be imported into the project.");
            result.Check("Character material exists", AssetDatabase.LoadAssetAtPath<Material>(CharacterMaterial) != null,
                "Re-run the character importer to generate the URP material.");
            result.Check("CC0 locomotion animation library exists",
                AssetDatabase.LoadAssetAtPath<GameObject>(AnimationLibrary) != null,
                "Re-run the character importer to fetch the Quaternius Universal Animation Library.");
            AnimatorController locomotion = AssetDatabase.LoadAssetAtPath<AnimatorController>(LocomotionController);
            result.Check("President locomotion Animator Controller exists",
                locomotion != null,
                "Re-run the character importer to build the Idle/Walk/Sprint blend tree.");
            bool hasLocomotionBlendTree = false;
            if (locomotion != null)
            {
                foreach (ChildAnimatorState child in locomotion.layers[0].stateMachine.states)
                {
                    if (child.state.motion is BlendTree tree && tree.children.Length >= 3)
                        hasLocomotionBlendTree = true;
                }
            }
            result.Check("Animator Controller contains three-way locomotion Blend Tree",
                hasLocomotionBlendTree,
                "The controller must contain Idle, Walk and Sprint motion children.");

            var pipeline = GraphicsSettings.defaultRenderPipeline;
            result.Check("URP render pipeline assigned", pipeline != null &&
                pipeline.GetType().FullName.Contains("UniversalRenderPipelineAsset"),
                "Assign a Universal Render Pipeline asset in Project Settings → Graphics.");

            string[] enabledScenes = GetEnabledScenes();
            result.Check("At least one enabled build scene", enabledScenes.Length > 0,
                "Add the playable scene to Build Settings.");
            bool playableInBuild = Array.IndexOf(enabledScenes, PlayableScene) >= 0;
            result.Check("Novograd playable scene is in Build Settings", playableInBuild,
                "Enable " + PlayableScene + " in Build Settings.");

            if (AssetDatabase.LoadAssetAtPath<SceneAsset>(PlayableScene) != null)
                AuditPlayableScene(result);

            result.Check("Android application identifier configured",
                !string.IsNullOrWhiteSpace(PlayerSettings.GetApplicationIdentifier(BuildTargetGroup.Android)) &&
                PlayerSettings.GetApplicationIdentifier(BuildTargetGroup.Android).Contains("."),
                "Set a reverse-domain Android package identifier.");
            result.Check("Unity Input System enabled",
                PlayerSettings.GetPropertyInt("activeInputHandler", BuildTargetGroup.Unknown) == 1 ||
                PlayerSettings.GetPropertyInt("activeInputHandler", BuildTargetGroup.Unknown) == 2,
                "Set Active Input Handling to Input System Package (New) or Both.");
            result.Check("Landscape orientation configured",
                PlayerSettings.defaultInterfaceOrientation == UIOrientation.LandscapeLeft ||
                PlayerSettings.defaultInterfaceOrientation == UIOrientation.LandscapeRight,
                "Set the default interface orientation to Landscape.");
            result.Check("Android ARM64 architecture enabled",
                (PlayerSettings.Android.targetArchitectures & AndroidArchitecture.ARM64) != 0,
                "Enable ARM64 in Android Player Settings.");
            result.Check("Android IL2CPP scripting backend configured",
                PlayerSettings.GetScriptingBackend(BuildTargetGroup.Android) == ScriptingImplementation.IL2CPP,
                "Set the Android scripting backend to IL2CPP.");
            result.Check("Android minimum API level is supported",
                (int)PlayerSettings.Android.minSdkVersion >= (int)AndroidSdkVersions.AndroidApiLevel25,
                "Set the Android minimum API level to 25 or higher.");
            result.Check("Android output configured as APK",
                !EditorUserBuildSettings.buildAppBundle,
                "Disable Build App Bundle to produce an APK.");

            return result;
        }

        private static void AuditPlayableScene(AuditResult result)
        {
            Scene scene = SceneManager.GetSceneByPath(PlayableScene);
            bool openedByAudit = false;
            try
            {
                if (!scene.IsValid() || !scene.isLoaded)
                {
                    scene = EditorSceneManager.OpenScene(PlayableScene, OpenSceneMode.Additive);
                    openedByAudit = true;
                }
                GameObject[] roots = scene.GetRootGameObjects();
                bool hasPlayer = false;
                bool hasCamera = false;
                bool hasHud = false;
                bool hasVehicle = false;
                foreach (GameObject root in roots)
                {
                    if (root.GetComponentInChildren<ThirdPersonMobileController>(true) != null)
                        hasPlayer = true;
                    if (root.GetComponentInChildren<ThirdPersonCameraRig>(true) != null)
                        hasCamera = true;
                    if (root.GetComponentInChildren<LandscapeMobileHUD>(true) != null)
                        hasHud = true;
                    if (root.GetComponentInChildren<VehicleController>(true) != null)
                        hasVehicle = true;
                }
                result.Check("Scene contains mobile third-person player", hasPlayer,
                    "Instantiate the player prefab into Novograd_Playable.");
                result.Check("Scene contains third-person camera rig", hasCamera,
                    "Add the Main Camera with ThirdPersonCameraRig.");
                result.Check("Scene contains landscape mobile HUD", hasHud,
                    "Add LandscapeMobileHUD to the playable scene.");
                result.Check("Scene contains a drivable presidential SUV", hasVehicle,
                    "Instantiate Vehicle_Presidential_SUV in the playable city scene.");
            }
            catch (Exception exception)
            {
                result.Error("Playable scene can be opened", exception.Message);
            }
            finally
            {
                if (openedByAudit && scene.IsValid() && scene.isLoaded)
                    EditorSceneManager.CloseScene(scene, true);
            }

            GameObject prefab = null;
            try
            {
                prefab = PrefabUtility.LoadPrefabContents(PlayerPrefab);
                result.Check("Player prefab has CharacterController",
                    prefab.GetComponent<CharacterController>() != null,
                    "Add CharacterController to the player prefab root.");
                result.Check("Player prefab has mobile controller",
                    prefab.GetComponent<ThirdPersonMobileController>() != null,
                    "Add ThirdPersonMobileController to the player prefab root.");
                result.Check("Player prefab has vehicle interaction",
                    prefab.GetComponent<VehicleInteractionController>() != null,
                    "Add VehicleInteractionController to the player prefab root.");
                result.Check("Player prefab uses a skinned character mesh",
                    prefab.GetComponentInChildren<SkinnedMeshRenderer>(true) != null,
                    "Reimport the rigged humanoid FBX; do not replace it with primitive geometry.");
                Animator animator = prefab.GetComponentInChildren<Animator>(true);
                result.Check("Player prefab has a valid Humanoid Avatar",
                    animator != null && animator.avatar != null && animator.avatar.isValid,
                    "Re-run the Quaternius importer and assign its Humanoid Avatar.");
                result.Check("Player prefab has a locomotion Animator Controller",
                    animator != null && animator.runtimeAnimatorController != null &&
                    animator.runtimeAnimatorController.name == "AC_President_Locomotion",
                    "Re-run the Quaternius importer and assign the locomotion controller.");
            }
            catch (Exception exception)
            {
                result.Error("Player prefab can be inspected", exception.Message);
            }
            finally
            {
                if (prefab != null)
                    PrefabUtility.UnloadPrefabContents(prefab);
            }

            GameObject vehiclePrefab = null;
            try
            {
                vehiclePrefab = PrefabUtility.LoadPrefabContents(VehiclePrefab);
                result.Check("SUV prefab has Rigidbody", vehiclePrefab.GetComponent<Rigidbody>() != null,
                    "Add a Rigidbody to the presidential SUV prefab.");
                result.Check("SUV prefab has BoxCollider", vehiclePrefab.GetComponent<BoxCollider>() != null,
                    "Add an invisible BoxCollider to the presidential SUV prefab.");
                VehicleController vehicleController = vehiclePrefab.GetComponent<VehicleController>();
                result.Check("SUV prefab has VehicleController", vehicleController != null,
                    "Add VehicleController and assign the driver/camera anchors.");
                result.Check("SUV prefab has driver and camera anchors",
                    vehicleController != null && vehicleController.HasRequiredAnchors,
                    "Assign DriverSeatAnchor and VehicleCameraAnchor in the vehicle prefab.");
                result.Check("SUV prefab contains authored vehicle meshes",
                    vehiclePrefab.GetComponentInChildren<Renderer>(true) != null,
                    "Use the imported Kenney luxury SUV prefab as the visual child.");
            }
            catch (Exception exception)
            {
                result.Error("Presidential SUV prefab can be inspected", exception.Message);
            }
            finally
            {
                if (vehiclePrefab != null)
                    PrefabUtility.UnloadPrefabContents(vehiclePrefab);
            }
        }

        private static string[] GetEnabledScenes()
        {
            var scenes = new System.Collections.Generic.List<string>();
            foreach (EditorBuildSettingsScene scene in EditorBuildSettings.scenes)
                if (scene.enabled && !string.IsNullOrWhiteSpace(scene.path))
                    scenes.Add(scene.path);
            return scenes.ToArray();
        }

        private static string WriteAuditReport(AuditResult result)
        {
            string path = AuditReportPath;
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            File.WriteAllText(path, result.ToString(), new UTF8Encoding(false));
            Debug.Log("IRON MANDATE audit: " + result.Errors + " error(s), " +
                result.Warnings + " warning(s). Report: " + path);
            return path;
        }

        private sealed class AuditResult
        {
            private readonly StringBuilder lines = new StringBuilder();
            public int Errors { get; private set; }
            public int Warnings { get; private set; }

            public void Check(string name, bool passed, string remediation)
            {
                lines.AppendLine((passed ? "[PASS] " : "[FAIL] ") + name);
                if (!passed)
                {
                    Errors++;
                    lines.AppendLine("       Fix: " + remediation);
                    Debug.LogError("[IRON MANDATE] " + name + " — " + remediation);
                }
                else Debug.Log("[IRON MANDATE] PASS: " + name);
            }

            public void Error(string name, string detail)
            {
                Errors++;
                lines.AppendLine("[FAIL] " + name + ": " + detail);
                Debug.LogError("[IRON MANDATE] " + name + ": " + detail);
            }

            public override string ToString()
            {
                return "IRON MANDATE — Unity project audit\n" +
                    "Generated: " + DateTime.UtcNow.ToString("u") + "\n" +
                    "Errors: " + Errors + " | Warnings: " + Warnings + "\n\n" + lines;
            }
        }
    }
}
#endif
