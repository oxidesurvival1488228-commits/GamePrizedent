using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.Controls;
using InputTouchPhase = UnityEngine.InputSystem.TouchPhase;
using IronMandate.Player;

namespace IronMandate.UI
{
    /// <summary>
    /// Landscape touch HUD prototype. Input is read through the Input System;
    /// IMGUI is used only to draw labels and touch-zone hints.
    /// </summary>
    public sealed class LandscapeMobileHUD : MonoBehaviour
    {
        private GUIStyle labelStyle;
        private GUIStyle hintStyle;
        private GUIStyle vehicleStyle;
        private VehicleInteractionController vehicleInteraction;
        private int moveFingerId = -1;
        private int lookFingerId = -1;
        private int sprintFingerId = -1;
        private Vector2 moveOrigin;
        private Vector2 lastLookPosition;

        private void Awake()
        {
            vehicleInteraction = FindFirstObjectByType<VehicleInteractionController>();
        }

        private void Update()
        {
            if (vehicleInteraction == null)
                vehicleInteraction = FindFirstObjectByType<VehicleInteractionController>();
            ThirdPersonMobileController.MoveInput = Vector2.zero;
            ThirdPersonMobileController.LookInput = Vector2.zero;
            ThirdPersonMobileController.SprintHeld = false;

            Touchscreen touchscreen = Touchscreen.current;
            if (touchscreen == null)
                return;

            foreach (TouchControl touch in touchscreen.touches)
            {
                int fingerId = touch.touchId.ReadValue();
                Vector2 position = touch.position.ReadValue();
                InputTouchPhase phase = touch.phase.ReadValue();

                if (phase == InputTouchPhase.Began)
                {
                    if (position.x > Screen.width * 0.78f && position.y < Screen.height * 0.28f)
                    {
                        sprintFingerId = fingerId;
                    }
                    else if (position.x < Screen.width * 0.46f &&
                             position.y > Screen.height * 0.18f &&
                             position.y < Screen.height * 0.88f)
                    {
                        moveFingerId = fingerId;
                        moveOrigin = position;
                    }
                    else if (position.x >= Screen.width * 0.78f &&
                             position.y > Screen.height * 0.30f &&
                             position.y < Screen.height * 0.45f)
                    {
                        // Reserved for the vehicle interaction button.
                    }
                    else if (position.x >= Screen.width * 0.48f)
                    {
                        lookFingerId = fingerId;
                        lastLookPosition = position;
                    }
                }

                if (fingerId == moveFingerId && touch.press.isPressed)
                {
                    Vector2 delta = position - moveOrigin;
                    float radius = Mathf.Max(90f, Screen.height * 0.16f);
                    ThirdPersonMobileController.MoveInput =
                        Vector2.ClampMagnitude(delta / radius, 1f);
                }

                if (fingerId == lookFingerId && touch.press.isPressed)
                {
                    Vector2 delta = position - lastLookPosition;
                    ThirdPersonMobileController.LookInput += delta * 0.012f;
                    lastLookPosition = position;
                }

                if (!touch.press.isPressed ||
                    phase == InputTouchPhase.Ended ||
                    phase == InputTouchPhase.Canceled)
                {
                    if (fingerId == moveFingerId) moveFingerId = -1;
                    if (fingerId == lookFingerId) lookFingerId = -1;
                    if (fingerId == sprintFingerId) sprintFingerId = -1;
                }

                if (fingerId == sprintFingerId && touch.press.isPressed)
                    ThirdPersonMobileController.SprintHeld = true;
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
            vehicleStyle = new GUIStyle(GUI.skin.button)
            {
                fontSize = 20,
                fontStyle = FontStyle.Bold,
                alignment = TextAnchor.MiddleCenter
            };
            hintStyle = new GUIStyle(GUI.skin.box)
            {
                fontSize = 18,
                fontStyle = FontStyle.Bold,
                alignment = TextAnchor.MiddleCenter,
                normal = { textColor = Color.white }
            };
        }

        private void OnGUI()
        {
            EnsureStyles();
            float scale = Mathf.Clamp(Screen.height / 720f, 0.8f, 1.5f);
            Matrix4x4 old = GUI.matrix;
            GUI.matrix = Matrix4x4.TRS(Vector3.zero, Quaternion.identity, Vector3.one * scale);

            float width = Screen.width / scale;
            float height = Screen.height / scale;
            GUI.Label(new Rect(22, 16, 500, 36),
                "РЕСПУБЛИКА ВЕЛОРИЯ  •  НОВОГРАД", labelStyle);
            GUI.Label(new Rect(22, 50, 320, 30),
                "Президентская программа", labelStyle);

            GUI.Box(new Rect(34, height - 190, 180, 150),
                "ЗОНА ДВИЖЕНИЯ", hintStyle);
            GUI.Box(new Rect(width - 220, height - 112, 184, 74),
                "УДЕРЖИВАТЬ: БЕГ", hintStyle);
            if (vehicleInteraction != null && vehicleInteraction.IsDriving &&
                vehicleInteraction.ActiveVehicle != null)
            {
                GUI.Label(new Rect(width - 300, 68, 250, 42),
                    vehicleInteraction.ActiveVehicle.CurrentSpeedKmh.ToString("0") + " КМ/Ч", labelStyle);
            }
            if (vehicleInteraction != null && vehicleInteraction.CanInteract)
            {
                string action = vehicleInteraction.IsDriving ? "ВЫЙТИ ИЗ АВТО" : "СЕСТЬ В АВТО";
                if (GUI.Button(new Rect(width - 240, height - 300, 204, 72), action, vehicleStyle))
                    vehicleInteraction.Interact();
            }
            GUI.Box(new Rect(width - 370, 18, 340, 42),
                "ЗАДАНИЕ: Осмотр города", hintStyle);

            GUI.matrix = old;
        }
    }
}
