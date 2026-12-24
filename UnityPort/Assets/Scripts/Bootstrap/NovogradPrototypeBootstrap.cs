using UnityEngine;
using IronMandate.Player;
using IronMandate.UI;

namespace IronMandate.Bootstrap
{
    /// <summary>Builds a lightweight placeholder street scene so the Unity port has a playable starting point.</summary>
    public static class NovogradPrototypeBootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        private static void EnsurePrototype()
        {
            if (Object.FindFirstObjectByType<NovogradPrototypeMarker>() != null)
                return;

            var root = new GameObject("IRON MANDATE — Новоград Prototype");
            root.AddComponent<NovogradPrototypeMarker>();
            BuildLighting();
            BuildCity(root.transform);
            BuildPlayer(root.transform);
            var hud = new GameObject("Landscape Mobile HUD");
            hud.transform.SetParent(root.transform);
            hud.AddComponent<LandscapeMobileHUD>();
        }

        private static void BuildLighting()
        {
            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.42f, 0.52f, 0.66f);
            RenderSettings.ambientEquatorColor = new Color(0.30f, 0.32f, 0.35f);
            RenderSettings.ambientGroundColor = new Color(0.12f, 0.13f, 0.15f);
            var sun = new GameObject("Novograd Sun");
            var light = sun.AddComponent<Light>();
            light.type = LightType.Directional;
            light.intensity = 1.25f;
            light.color = new Color(1f, 0.91f, 0.78f);
            light.shadows = LightShadows.Soft;
            sun.transform.rotation = Quaternion.Euler(42f, -28f, 0f);
        }

        private static void BuildCity(Transform parent)
        {
            Material road = MakeMaterial(new Color(0.095f, 0.105f, 0.12f), 0.05f);
            Material pavement = MakeMaterial(new Color(0.36f, 0.37f, 0.38f), 0f);
            Material[] facades =
            {
                MakeMaterial(new Color(0.58f, 0.61f, 0.64f), 0.05f),
                MakeMaterial(new Color(0.72f, 0.66f, 0.55f), 0.05f),
                MakeMaterial(new Color(0.38f, 0.47f, 0.53f), 0.08f),
                MakeMaterial(new Color(0.66f, 0.67f, 0.63f), 0.04f)
            };
            Material glass = MakeMaterial(new Color(0.12f, 0.24f, 0.31f), 0.72f);
            Material marking = MakeMaterial(new Color(0.88f, 0.83f, 0.64f), 0.05f);

            CreateCube("Asphalt avenue", parent, new Vector3(0, -0.18f, 0), new Vector3(18, 0.3f, 150), road);
            CreateCube("West sidewalk", parent, new Vector3(-11, -0.02f, 0), new Vector3(4, 0.35f, 150), pavement);
            CreateCube("East sidewalk", parent, new Vector3(11, -0.02f, 0), new Vector3(4, 0.35f, 150), pavement);
            for (int z = -68; z <= 68; z += 12)
                CreateCube("Road center dash", parent, new Vector3(0, 0.0f, z), new Vector3(0.22f, 0.04f, 5.5f), marking);

            for (int side = -1; side <= 1; side += 2)
            {
                for (int i = 0; i < 7; i++)
                {
                    float z = -52f + i * 17f;
                    float height = 12f + (i % 3) * 5f;
                    float x = side * (19f + (i % 2) * 2f);
                    Material facade = facades[(i + (side > 0 ? 1 : 0)) % facades.Length];
                    CreateCube("Novograd block " + side + "-" + i, parent,
                        new Vector3(x, height * 0.5f, z),
                        new Vector3(13f, height, 13f), facade);
                    for (int floor = 1; floor < Mathf.FloorToInt(height / 3.2f); floor++)
                    {
                        for (int col = -1; col <= 1; col++)
                        {
                            var window = CreateCube("Facade window", parent,
                                new Vector3(x + col * 3.5f, floor * 3.2f, z - 6.56f),
                                new Vector3(2.1f, 1.35f, 0.08f), glass);
                            window.transform.SetParent(parent, true);
                        }
                    }
                }
            }

            CreateCube("Government House", parent, new Vector3(0, 7f, 62f),
                new Vector3(28f, 14f, 18f), facades[0]);
            CreateCube("Government House portico", parent, new Vector3(0, 3f, 51.8f),
                new Vector3(16f, 6f, 2f), facades[1]);
        }

        private static void BuildPlayer(Transform parent)
        {
            var player = new GameObject("Player — Президент");
            player.transform.SetParent(parent);
            player.transform.position = new Vector3(0f, 1.2f, -8f);
            var controller = player.AddComponent<CharacterController>();
            controller.height = 1.8f;
            controller.radius = 0.38f;
            controller.center = new Vector3(0f, 0.9f, 0f);

            var body = GameObject.CreatePrimitive(PrimitiveType.Capsule);
            body.name = "Player visual";
            body.transform.SetParent(player.transform);
            body.transform.localPosition = new Vector3(0f, 0.9f, 0f);
            body.transform.localScale = new Vector3(0.72f, 0.9f, 0.72f);
            Object.Destroy(body.GetComponent<Collider>());
            body.GetComponent<Renderer>().material = MakeMaterial(new Color(0.12f, 0.16f, 0.22f), 0.15f);

            var pivot = new GameObject("Camera Pivot").transform;
            pivot.SetParent(player.transform);
            pivot.localPosition = new Vector3(0f, 1.55f, 0f);
            var cameraObject = new GameObject("Main Camera");
            var camera = cameraObject.AddComponent<Camera>();
            camera.tag = "MainCamera";
            camera.fieldOfView = 62f;
            camera.nearClipPlane = 0.1f;
            camera.farClipPlane = 220f;
            cameraObject.AddComponent<AudioListener>();
            cameraObject.transform.position = pivot.position + new Vector3(0f, 3.1f, -6.5f);
            cameraObject.transform.LookAt(pivot.position + Vector3.up * 0.35f);
            var follow = cameraObject.AddComponent<PrototypeCameraFollow>();
            follow.target = pivot;
            follow.distance = 6.5f;
            follow.height = 3.1f;
            player.AddComponent<ThirdPersonMobileController>().SetCameraPivot(pivot);
        }

        private static GameObject CreateCube(string name, Transform parent, Vector3 position, Vector3 scale, Material material)
        {
            var obj = GameObject.CreatePrimitive(PrimitiveType.Cube);
            obj.name = name;
            obj.transform.SetParent(parent);
            obj.transform.position = position;
            obj.transform.localScale = scale;
            obj.GetComponent<Renderer>().material = material;
            return obj;
        }

        private static Material MakeMaterial(Color color, float smoothness)
        {
            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null) shader = Shader.Find("Standard");
            var material = new Material(shader);
            material.color = color;
            if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", smoothness);
            return material;
        }
    }

    public sealed class NovogradPrototypeMarker : MonoBehaviour { }

    public sealed class PrototypeCameraFollow : MonoBehaviour
    {
        public Transform target;
        public float distance = 6.5f;
        public float height = 3.1f;
        private void LateUpdate()
        {
            if (target == null) return;
            Vector3 desired = target.position - target.forward * distance + Vector3.up * height;
            transform.position = Vector3.Lerp(transform.position, desired, Time.deltaTime * 8f);
            transform.LookAt(target.position + Vector3.up * 0.35f);
        }
    }
}
