using UnityEngine;

namespace IronMandate.Player
{
    [DisallowMultipleComponent]
    public sealed class ThirdPersonCameraRig : MonoBehaviour
    {
        public Transform target;
        [Min(1f)] public float distance = 5.2f;
        [Min(0.5f)] public float height = 2.4f;
        [Min(0.1f)] public float positionSharpness = 10f;
        public Vector3 shoulderOffset = new Vector3(0.55f, 0.25f, 0f);

        private void LateUpdate()
        {
            if (target == null) return;

            Vector3 offset = target.rotation * new Vector3(
                shoulderOffset.x, height + shoulderOffset.y, -distance);
            Vector3 desiredPosition = target.position + offset;
            transform.position = Vector3.Lerp(
                transform.position, desiredPosition,
                1f - Mathf.Exp(-positionSharpness * Time.deltaTime));

            Vector3 lookPoint = target.position + Vector3.up * 0.25f;
            transform.rotation = Quaternion.LookRotation(
                lookPoint - transform.position, Vector3.up);
        }
    }
}
