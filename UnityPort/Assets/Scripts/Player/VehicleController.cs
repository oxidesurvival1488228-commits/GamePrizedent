using UnityEngine;

namespace IronMandate.Player
{
    [DisallowMultipleComponent]
    [RequireComponent(typeof(Rigidbody), typeof(BoxCollider))]
    public sealed class VehicleController : MonoBehaviour
    {
        [SerializeField] private Transform seatAnchor;
        [SerializeField] private Transform cameraAnchor;
        [SerializeField, Min(0.1f)] private float acceleration = 9.5f;
        [SerializeField, Min(1f)] private float maximumForwardSpeed = 24f;
        [SerializeField, Min(1f)] private float maximumReverseSpeed = 7f;
        [SerializeField, Min(1f)] private float steeringDegrees = 82f;
        [SerializeField, Range(0f, 20f)] private float lateralGrip = 5.5f;
        [SerializeField, Range(0f, 5f)] private float rollingResistance = 0.65f;

        private Rigidbody body;
        private VehicleInteractionController driver;
        private float cameraYaw;
        private float cameraPitch = 9f;

        public Transform CameraAnchor => cameraAnchor;
        public bool IsOccupied => driver != null;
        public bool HasRequiredAnchors => seatAnchor != null && cameraAnchor != null;
        public float CurrentSpeedKmh => body != null ? body.velocity.magnitude * 3.6f : 0f;

        private void Awake()
        {
            body = GetComponent<Rigidbody>();
            body.mass = 1750f;
            body.drag = 0.12f;
            body.angularDrag = 2.8f;
            body.interpolation = RigidbodyInterpolation.Interpolate;
            body.collisionDetectionMode = CollisionDetectionMode.ContinuousDynamic;
            body.constraints = RigidbodyConstraints.FreezeRotationX | RigidbodyConstraints.FreezeRotationZ;
            body.centerOfMass = new Vector3(0f, -0.42f, 0f);
        }

        public void Configure(Transform seat, Transform camera)
        {
            seatAnchor = seat;
            cameraAnchor = camera;
        }

        public bool Enter(VehicleInteractionController candidate)
        {
            if (candidate == null || driver != null || seatAnchor == null || cameraAnchor == null)
                return false;

            driver = candidate;
            cameraYaw = 0f;
            cameraPitch = 9f;
            driver.EnterVehicle(this, seatAnchor);
            return true;
        }

        public void Exit()
        {
            if (driver == null)
                return;

            VehicleInteractionController previousDriver = driver;
            driver = null;
            Vector3 exitPosition = transform.position + transform.right * 2.5f + Vector3.up * 2f;
            if (Physics.Raycast(exitPosition, Vector3.down, out RaycastHit groundHit,
                6f, Physics.DefaultRaycastLayers, QueryTriggerInteraction.Ignore))
                exitPosition = groundHit.point + Vector3.up * 0.15f;
            else
                exitPosition = transform.position + transform.right * 2.5f + Vector3.up * 0.25f;
            previousDriver.ExitVehicle(exitPosition, transform.rotation);
        }

        private void Update()
        {
            if (driver == null)
                return;

            Vector2 look = ThirdPersonMobileController.LookInput;
            ThirdPersonMobileController.LookInput = Vector2.zero;
            Mouse mouse = Mouse.current;
            if (mouse != null && mouse.rightButton.isPressed)
                look += mouse.delta.ReadValue() * 0.025f;
            cameraYaw += look.x * 2.2f;
            cameraPitch = Mathf.Clamp(cameraPitch - look.y * 1.35f, -2f, 24f);
            cameraAnchor.localRotation = Quaternion.Euler(cameraPitch, cameraYaw, 0f);
        }

        private void FixedUpdate()
        {
            if (driver == null)
                return;

            Vector2 input = ThirdPersonMobileController.MoveInput;
            Keyboard keyboard = Keyboard.current;
            bool boost = ThirdPersonMobileController.SprintHeld;
            if (keyboard != null)
            {
                Vector2 keyboardInput = Vector2.zero;
                if (keyboard.wKey.isPressed || keyboard.upArrowKey.isPressed) keyboardInput.y += 1f;
                if (keyboard.sKey.isPressed || keyboard.downArrowKey.isPressed) keyboardInput.y -= 1f;
                if (keyboard.dKey.isPressed || keyboard.rightArrowKey.isPressed) keyboardInput.x += 1f;
                if (keyboard.aKey.isPressed || keyboard.leftArrowKey.isPressed) keyboardInput.x -= 1f;
                input += keyboardInput;
                boost |= keyboard.leftShiftKey.isPressed || keyboard.rightShiftKey.isPressed;
            }
            input = Vector2.ClampMagnitude(input, 1f);
            float forwardSpeed = Vector3.Dot(body.velocity, transform.forward);

            float speedLimit = input.y >= 0f ? maximumForwardSpeed : maximumReverseSpeed;
            if (Mathf.Abs(forwardSpeed) > speedLimit)
            {
                float excess = Mathf.Abs(forwardSpeed) - speedLimit;
                body.AddForce(-transform.forward * Mathf.Sign(forwardSpeed) * excess * 3f,
                    ForceMode.Acceleration);
            }

            float throttle = input.y * (boost ? 1.25f : 1f);
            body.AddForce(transform.forward * throttle * acceleration,
                ForceMode.Acceleration);

            Vector3 localVelocity = transform.InverseTransformDirection(body.velocity);
            body.AddForce(-transform.right * localVelocity.x * lateralGrip,
                ForceMode.Acceleration);

            if (Mathf.Abs(input.y) < 0.04f)
                body.AddForce(-transform.forward * forwardSpeed * rollingResistance,
                    ForceMode.Acceleration);

            float steeringFactor = Mathf.Clamp01(Mathf.Abs(forwardSpeed) / 2.5f);
            float direction = Mathf.Abs(forwardSpeed) > 0.2f
                ? Mathf.Sign(forwardSpeed)
                : Mathf.Sign(input.y);
            float yaw = input.x * steeringDegrees * steeringFactor * direction * Time.fixedDeltaTime;
            body.MoveRotation(body.rotation * Quaternion.Euler(0f, yaw, 0f));
        }

        private void OnDisable()
        {
            if (driver != null)
                Exit();
        }
    }
}
