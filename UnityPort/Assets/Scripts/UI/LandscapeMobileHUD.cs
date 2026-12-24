using UnityEngine;
using IronMandate.Player;

namespace IronMandate.UI
{
    /// <summary>Simple runtime HUD prototype. Replace with authored Canvas UI in production.</summary>
    public sealed class LandscapeMobileHUD : MonoBehaviour
    {
        private GUIStyle labelStyle;
        private GUIStyle buttonStyle;
        private bool sprint;
        private int lookFingerId = -1;
        private Vector2 lastLookPosition;

        private void Update()
        {
            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch touch = Input.GetTouch(i);
                if (touch.phase == TouchPhase.Began && touch.position.x > Screen.width * 0.48f)
                {
                    lookFingerId = touch.fingerId;
                    lastLookPosition = touch.position;
                }
                else if (touch.fingerId == lookFingerId)
                {
                    if (touch.phase == TouchPhase.Moved)
                    {
                        Vector2 delta = touch.position - lastLookPosition;
                        ThirdPersonMobileController.LookInput += delta * 0.012f;
                        lastLookPosition = touch.position;
                    }
                    else if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
                    {
                        lookFingerId = -1;
                    }
                }
            }
        }

        private void EnsureStyles()
        {
            if (labelStyle != null) return;
            labelStyle = new GUIStyle(GUI.skin.label)
            {
                fontSize = 22,
                fontStyle = FontStyle.Bold,
                normal = { textColor = Color.white }
            };
            buttonStyle = new GUIStyle(GUI.skin.button)
            {
                fontSize = 20,
                fontStyle = FontStyle.Bold
            };
        }

        private void OnGUI()
        {
            EnsureStyles();
            float scale = Mathf.Clamp(Screen.height / 720f, 0.8f, 1.5f);
            Matrix4x4 old = GUI.matrix;
            GUI.matrix = Matrix4x4.TRS(Vector3.zero, Quaternion.identity, Vector3.one * scale);

            GUI.Label(new Rect(22, 16, 440, 36), "РЕСПУБЛИКА ВЕЛОРИЯ  •  НОВОГРАД", labelStyle);
            GUI.Label(new Rect(22, 50, 260, 30), "Президентская программа", labelStyle);

            float w = Screen.width / scale;
            float h = Screen.height / scale;
            float size = 72f;
            float gap = 12f;
            float left = 28f;
            float bottom = h - size - 28f;

            ThirdPersonMobileController.MoveInput = Vector2.zero;
            if (GUI.RepeatButton(new Rect(left + size + gap, bottom, size, size), "▲", buttonStyle))
                ThirdPersonMobileController.MoveInput += Vector2.up;
            if (GUI.RepeatButton(new Rect(left + size + gap, bottom + size + gap, size, size), "▼", buttonStyle))
                ThirdPersonMobileController.MoveInput += Vector2.down;
            if (GUI.RepeatButton(new Rect(left, bottom + size + gap, size, size), "◀", buttonStyle))
                ThirdPersonMobileController.MoveInput += Vector2.left;
            if (GUI.RepeatButton(new Rect(left + (size + gap) * 2f, bottom + size + gap, size, size), "▶", buttonStyle))
                ThirdPersonMobileController.MoveInput += Vector2.right;

            float right = w - 190f;
            sprint = GUI.Toggle(new Rect(right, h - 105f, 160f, 66f), sprint, "БЕГ", buttonStyle);
            ThirdPersonMobileController.SprintHeld = sprint;

            GUI.Label(new Rect(w - 300f, 18f, 270f, 34f), "ЗАДАНИЕ: Осмотр города", labelStyle);
            GUI.matrix = old;
        }
    }
}
