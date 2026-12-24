using UnityEngine;
using UnityEngine.InputSystem;

namespace IronMandate.Player
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class ThirdPersonMobileController : MonoBehaviour
    {
        [SerializeField, Min(0.1f)] private float moveSpeed = 5.2f;
        [SerializeField, Min(1f)] private float sprintMultiplier = 1.55f;
        [SerializeField] private float gravity = -22f;
        [SerializeField, Min(0.1f)] private float turnSpeed = 14f;
        [SerializeField] private Transform cameraPivot;

        private CharacterController controller;
        private Animator animator;
        private static readonly int SpeedParameter = Animator.StringToHash("Speed");
        private float verticalVelocity;
        private float cameraYaw;
        private float cameraPitch = 18f;

        public static Vector2 MoveInput { get; set; }
        public static Vector2 LookInput { get; set; }
        public static bool SprintHeld { get; set; }

        private void Awake()
        {
            controller = GetComponent<CharacterController>();
            animator = GetComponentInChildren<Animator>(true);
            cameraYaw = transform.eulerAngles.y;
        }

        private void Update()
        {
            Vector2 move = Vector2.ClampMagnitude(MoveInput, 1f);
            bool sprint = SprintHeld;

            Keyboard keyboard = Keyboard.current;
            if (keyboard != null)
            {
                Vector2 keyboardMove = Vector2.zero;
                if (keyboard.wKey.isPressed || keyboard.upArrowKey.isPressed) keyboardMove.y += 1f;
                if (keyboard.sKey.isPressed || keyboard.downArrowKey.isPressed) keyboardMove.y -= 1f;
                if (keyboard.dKey.isPressed || keyboard.rightArrowKey.isPressed) keyboardMove.x += 1f;
                if (keyboard.aKey.isPressed || keyboard.leftArrowKey.isPressed) keyboardMove.x -= 1f;
                move = Vector2.ClampMagnitude(move + keyboardMove, 1f);
                sprint |= keyboard.leftShiftKey.isPressed || keyboard.rightShiftKey.isPressed;
            }

            Mouse mouse = Mouse.current;
            if (mouse != null && mouse.rightButton.isPressed)
                LookInput += mouse.delta.ReadValue() * 0.025f;

            cameraYaw += LookInput.x * 2.2f;
            cameraPitch = Mathf.Clamp(cameraPitch - LookInput.y * 1.4f, 8f, 55f);
            LookInput = Vector2.zero;

            Quaternion yawRotation = Quaternion.Euler(0f, cameraYaw, 0f);
            Vector3 forward = yawRotation * Vector3.forward;
            Vector3 right = yawRotation * Vector3.right;
            Vector3 direction = Vector3.ClampMagnitude(forward * move.y + right * move.x, 1f);

            if (controller.isGrounded && verticalVelocity < 0f)
                verticalVelocity = -2f;
            verticalVelocity += gravity * Time.deltaTime;

            float speed = moveSpeed * (sprint ? sprintMultiplier : 1f);
            controller.Move((direction * speed + Vector3.up * verticalVelocity) * Time.deltaTime);

            if (animator != null)
            {
                float animationSpeed = move.sqrMagnitude < 0.01f ? 0f : (sprint ? 1f : 0.5f);
                animator.SetFloat(SpeedParameter, animationSpeed, 0.12f, Time.deltaTime);
            }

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
