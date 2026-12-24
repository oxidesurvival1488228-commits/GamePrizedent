using UnityEngine;

namespace IronMandate.Player
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class ThirdPersonMobileController : MonoBehaviour
    {
        [SerializeField] private float moveSpeed = 5.2f;
        [SerializeField] private float sprintMultiplier = 1.55f;
        [SerializeField] private float gravity = -22f;
        [SerializeField] private float turnSpeed = 14f;
        [SerializeField] private Transform cameraPivot;

        private CharacterController controller;
        private float verticalVelocity;
        private float cameraYaw;
        private float cameraPitch = 18f;

        public static Vector2 MoveInput { get; set; }
        public static Vector2 LookInput { get; set; }
        public static bool SprintHeld { get; set; }

        private void Awake()
        {
            controller = GetComponent<CharacterController>();
            cameraYaw = transform.eulerAngles.y;
        }

        private void Update()
        {
            Vector2 move = Vector2.ClampMagnitude(MoveInput, 1f);
#if UNITY_EDITOR || UNITY_STANDALONE
            move += new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            move = Vector2.ClampMagnitude(move, 1f);
            if (Input.GetMouseButton(1))
            {
                LookInput += new Vector2(Input.GetAxis("Mouse X"), Input.GetAxis("Mouse Y")) * 3f;
            }
            SprintHeld = Input.GetKey(KeyCode.LeftShift);
#endif
            cameraYaw += LookInput.x * 2.2f;
            cameraPitch = Mathf.Clamp(cameraPitch - LookInput.y * 1.4f, 8f, 55f);
            LookInput = Vector2.zero;

            Vector3 forward = Quaternion.Euler(0f, cameraYaw, 0f) * Vector3.forward;
            Vector3 right = Quaternion.Euler(0f, cameraYaw, 0f) * Vector3.right;
            Vector3 direction = Vector3.ClampMagnitude(forward * move.y + right * move.x, 1f);

            if (controller.isGrounded && verticalVelocity < 0f)
                verticalVelocity = -2f;
            verticalVelocity += gravity * Time.deltaTime;

            float speed = moveSpeed * (SprintHeld ? sprintMultiplier : 1f);
            controller.Move((direction * speed + Vector3.up * verticalVelocity) * Time.deltaTime);

            if (direction.sqrMagnitude > 0.02f)
            {
                Quaternion target = Quaternion.LookRotation(direction, Vector3.up);
                transform.rotation = Quaternion.Slerp(transform.rotation, target, turnSpeed * Time.deltaTime);
            }

            if (cameraPivot != null)
                cameraPivot.rotation = Quaternion.Euler(cameraPitch, cameraYaw, 0f);
        }

        public void SetCameraPivot(Transform pivot) => cameraPivot = pivot;
    }
}
