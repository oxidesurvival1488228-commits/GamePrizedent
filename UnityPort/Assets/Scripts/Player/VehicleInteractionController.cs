using UnityEngine;
using UnityEngine.InputSystem;

namespace IronMandate.Player
{
    [DisallowMultipleComponent]
    public sealed class VehicleInteractionController : MonoBehaviour
    {
        [SerializeField, Min(1f)] private float interactionRadius = 3.8f;

        private CharacterController characterController;
        private ThirdPersonMobileController playerController;
        private Renderer[] playerRenderers;
        private VehicleController currentVehicle;
        private VehicleController nearbyVehicle;
        private ThirdPersonCameraRig cameraRig;
        private Transform originalCameraTarget;
        private float originalCameraDistance;
        private float originalCameraHeight;
        private float nextSearchTime;

        public bool IsDriving => currentVehicle != null;
        public bool CanInteract => IsDriving || nearbyVehicle != null;
        public VehicleController ActiveVehicle => currentVehicle;

        private void Awake()
        {
            characterController = GetComponent<CharacterController>();
            playerController = GetComponent<ThirdPersonMobileController>();
            playerRenderers = GetComponentsInChildren<Renderer>(true);
        }

        private void Update()
        {
            if (Keyboard.current != null && Keyboard.current.eKey.wasPressedThisFrame)
                Interact();

            if (currentVehicle != null)
                return;

            if (Time.unscaledTime >= nextSearchTime)
            {
                nextSearchTime = Time.unscaledTime + 0.25f;
                nearbyVehicle = FindNearbyVehicle();
            }
        }

        public void Interact()
        {
            if (currentVehicle != null)
            {
                currentVehicle.Exit();
                return;
            }

            VehicleController vehicle = nearbyVehicle != null ? nearbyVehicle : FindNearbyVehicle();
            if (vehicle != null && vehicle.Enter(this))
                nearbyVehicle = null;
        }

        public void EnterVehicle(VehicleController vehicle, Transform seatAnchor)
        {
            currentVehicle = vehicle;
            cameraRig = Camera.main != null
                ? Camera.main.GetComponent<ThirdPersonCameraRig>()
                : null;

            if (cameraRig != null)
            {
                originalCameraTarget = cameraRig.target;
                originalCameraDistance = cameraRig.distance;
                originalCameraHeight = cameraRig.height;
                cameraRig.target = vehicle.CameraAnchor;
                cameraRig.distance = 8.2f;
                cameraRig.height = 2.35f;
            }

            if (playerController != null)
                playerController.enabled = false;
            if (characterController != null)
                characterController.enabled = false;

            foreach (Renderer renderer in playerRenderers)
                renderer.enabled = false;

            transform.SetParent(seatAnchor, false);
            transform.localPosition = Vector3.zero;
            transform.localRotation = Quaternion.identity;
        }

        public void ExitVehicle(Vector3 position, Quaternion rotation)
        {
            transform.SetParent(null, true);
            transform.position = position;
            transform.rotation = rotation;

            if (characterController != null)
                characterController.enabled = true;
            if (playerController != null)
                playerController.enabled = true;

            foreach (Renderer renderer in playerRenderers)
                renderer.enabled = true;

            if (cameraRig != null)
            {
                cameraRig.target = originalCameraTarget;
                cameraRig.distance = originalCameraDistance;
                cameraRig.height = originalCameraHeight;
            }

            currentVehicle = null;
            nearbyVehicle = null;
            nextSearchTime = 0f;
        }

        private VehicleController FindNearbyVehicle()
        {
            VehicleController[] vehicles =
                FindObjectsByType<VehicleController>(FindObjectsSortMode.None);
            VehicleController best = null;
            float bestDistance = interactionRadius * interactionRadius;

            foreach (VehicleController vehicle in vehicles)
            {
                if (vehicle == null || vehicle.IsOccupied)
                    continue;

                float distance = (vehicle.transform.position - transform.position).sqrMagnitude;
                if (distance < bestDistance)
                {
                    bestDistance = distance;
                    best = vehicle;
                }
            }

            return best;
        }

        private void OnDisable()
        {
            if (currentVehicle != null)
                currentVehicle.Exit();
        }
    }
}
