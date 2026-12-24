using UnityEngine;

namespace IronMandate.Platform
{
    /// <summary>
    /// Conservative mobile defaults. Final quality tiers should be tuned
    /// against real Android devices once the first playable scene exists.
    /// </summary>
    public static class MobileQualityBootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
        private static void Apply()
        {
            QualitySettings.vSyncCount = 0;
            QualitySettings.antiAliasing = 2;
            QualitySettings.anisotropicFiltering = AnisotropicFiltering.Enable;
            QualitySettings.shadowResolution = ShadowResolution.Medium;
            QualitySettings.shadowDistance = 55f;
            QualitySettings.lodBias = 1.35f;
            QualitySettings.maximumLODLevel = 0;
            QualitySettings.streamingMipmapsActive = true;
        }
    }
}
