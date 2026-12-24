using UnityEngine;

namespace IronMandate.Platform
{
    /// <summary>
    /// Applies the mobile display policy before the first scene is loaded.
    /// The game is intentionally locked to landscape orientation.
    /// </summary>
    public static class AndroidDisplaySettings
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
        private static void Apply()
        {
            Screen.autorotateToPortrait = false;
            Screen.autorotateToPortraitUpsideDown = false;
            Screen.autorotateToLandscapeLeft = true;
            Screen.autorotateToLandscapeRight = true;
            Screen.orientation = ScreenOrientation.LandscapeLeft;

            Application.targetFrameRate = 60;
            QualitySettings.vSyncCount = 0;
            Screen.sleepTimeout = SleepTimeout.SystemSetting;
        }
    }
}
