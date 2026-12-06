#if UNITY_EDITOR
using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;

namespace Terravein.EditorTools
{
    /// <summary>
    /// Optional Unity 6 (6000.x) URP Orthographic Dimetric (30° / tiltY = 0.64) Turntable Baker.
    /// Exports .fbx/.glb Sovereign models directly into the canonical TERRAVEIN 3021
    /// `assets/atlases/hd_atlas_manifest.json` + PNG atlas contract consumed in O(1) by
    /// `HdIsometricAtlasRenderer` in Flutter/Flame.
    ///
    /// Note: Runtime CI/CD and production builds NEVER require Unity.exe; the Python + Pillow
    /// pipeline (`tool/build_hd_sovereign_atlases.py`) is the authoritative default builder.
    /// </summary>
    public sealed class SovereignTurntableBaker : EditorWindow
    {
        private const float DimetricPitchDeg = 30.0f; // cos(30°) ~ 0.866, sin(30°) = 0.50, tiltY = 0.64
        private const float DimetricYawBaseDeg = 45.0f;

        private GameObject _targetPrefab;
        private string _specId = "hero_solar:solo";
        private string _factionKey = "solar";
        private int _cellResolution = 300;
        private int _turntableAngles = 1;
        private string _outputDirectory = "Assets/TerraveinAtlasExport";

        [MenuItem("TERRAVEIN 3021/HD 2.5D Sovereign Turntable Baker")]
        public static void ShowWindow()
        {
            var win = GetWindow<SovereignTurntableBaker>("TERRAVEIN 3021 Turntable Baker");
            win.minSize = new Vector2(420, 260);
        }

        private void OnGUI()
        {
            GUILayout.Label("TERRAVEIN 3021 — Unity 6 URP Orthographic Dimetric Baker", EditorStyles.boldLabel);
            EditorGUILayout.Space(4);

            _targetPrefab = (GameObject)EditorGUILayout.ObjectField("Model Prefab (.fbx/.glb)", _targetPrefab, typeof(GameObject), false);
            _specId = EditorGUILayout.TextField("Canonical Spec ID", _specId);
            _factionKey = EditorGUILayout.TextField("Faction Atlas Key", _factionKey);
            _cellResolution = EditorGUILayout.IntSlider("Sprite Cell Resolution", _cellResolution, 128, 512);
            _turntableAngles = EditorGUILayout.IntPopup("Turntable Angles", _turntableAngles, new[] { "1 (Isometric Hero)", "8 (Octant)", "16 (Full Smooth)" }, new[] { 1, 8, 16 });
            _outputDirectory = EditorGUILayout.TextField("Output Directory", _outputDirectory);

            EditorGUILayout.Space(10);
            using (new EditorGUI.DisabledScope(_targetPrefab == null || string.IsNullOrWhiteSpace(_specId)))
            {
                if (GUILayout.Button("Bake Clean RGBA Sprite(s) & Manifest Snippet", GUILayout.Height(34)))
                {
                    BakePrefabToTerraveinAtlas();
                }
            }
        }

        private void BakePrefabToTerraveinAtlas()
        {
            Directory.CreateDirectory(_outputDirectory);
            var stageRoot = new GameObject("__TerraveinBakeStage__");
            var camObj = new GameObject("__TerraveinDimetricCam__");
            var keyLightObj = new GameObject("__TerraveinZenithLight__");
            var rimLightObj = new GameObject("__TerraveinRimLight__");
            var rt = new RenderTexture(_cellResolution, _cellResolution, 24, RenderTextureFormat.ARGB32);

            try
            {
                var instance = PrefabUtility.InstantiatePrefab(_targetPrefab, stageRoot.transform) as GameObject;
                if (instance == null)
                {
                    instance = Instantiate(_targetPrefab, stageRoot.transform);
                }
                instance.transform.localPosition = Vector3.zero;
                var bounds = ComputeHierarchyBounds(instance);
                instance.transform.localPosition = -bounds.center;

                float maxExtent = Mathf.Max(0.5f, Mathf.Max(bounds.extents.x, bounds.extents.y, bounds.extents.z));
                float camDist = maxExtent * 4.5f + 10f;

                var cam = camObj.AddComponent<Camera>();
                cam.orthographic = true;
                cam.orthographicSize = maxExtent * 1.32f;
                cam.clearFlags = CameraClearFlags.SolidColor;
                cam.backgroundColor = new Color(0f, 0f, 0f, 0f);
                cam.targetTexture = rt;
                cam.nearClipPlane = 0.05f;
                cam.farClipPlane = camDist * 2.5f + 50f;

                var keyLight = keyLightObj.AddComponent<Light>();
                keyLight.type = LightType.Directional;
                keyLight.intensity = 1.45f;
                keyLight.transform.rotation = Quaternion.Euler(52f, -38f, 0f);

                var rimLight = rimLightObj.AddComponent<Light>();
                rimLight.type = LightType.Directional;
                rimLight.intensity = 0.65f;
                rimLight.color = new Color(0.65f, 0.90f, 1.0f);
                rimLight.transform.rotation = Quaternion.Euler(22f, 145f, 0f);

                var exportedEntries = new List<string>();
                for (int i = 0; i < _turntableAngles; i++)
                {
                    float yaw = DimetricYawBaseDeg + (360f / _turntableAngles) * i;
                    var rot = Quaternion.Euler(DimetricPitchDeg, yaw, 0f);
                    camObj.transform.position = rot * new Vector3(0f, 0f, -camDist);
                    camObj.transform.LookAt(Vector3.zero);

                    cam.Render();
                    RenderTexture.active = rt;
                    var tex = new Texture2D(_cellResolution, _cellResolution, TextureFormat.RGBA32, false);
                    tex.ReadPixels(new Rect(0, 0, _cellResolution, _cellResolution), 0, 0);
                    tex.Apply();
                    RenderTexture.active = null;

                    string suffix = _turntableAngles > 1 ? $"_ang{i:00}" : "";
                    string safeName = _specId.Replace(":", "_") + suffix + ".png";
                    string fullPath = Path.Combine(_outputDirectory, safeName);
                    File.WriteAllBytes(fullPath, tex.EncodeToPNG());
                    DestroyImmediate(tex);

                    exportedEntries.Add(
                        $"    \"{_specId}{suffix}\": {{\"atlas\": \"atlas_{_factionKey}.png\", \"faction\": \"{_factionKey}\", \"anchorX\": 0.5, \"anchorY\": 0.88, \"cellScale\": 2.6, \"baseFacing\": \"right\", \"muzzleOffset\": [0.80, 0.42], \"rigPivot\": [0.50, 0.44]}}"
                    );
                }

                string snippetPath = Path.Combine(_outputDirectory, _specId.Replace(":", "_") + "_manifest_snippet.json");
                File.WriteAllText(snippetPath, "{\n  \"schemaVersion\": \"5.0.0\",\n  \"sprites\": {\n" + string.Join(",\n", exportedEntries) + "\n  }\n}\n");
                AssetDatabase.Refresh();
                Debug.Log($"[TERRAVEIN 3021] Baked {_turntableAngles} orthographic dimetric frame(s) for '{_specId}' into {_outputDirectory}");
            }
            finally
            {
                rt.Release();
                DestroyImmediate(rt);
                DestroyImmediate(stageRoot);
                DestroyImmediate(camObj);
                DestroyImmediate(keyLightObj);
                DestroyImmediate(rimLightObj);
            }
        }

        private static Bounds ComputeHierarchyBounds(GameObject root)
        {
            var renderers = root.GetComponentsInChildren<Renderer>();
            if (renderers.Length == 0) return new Bounds(Vector3.zero, Vector3.one);
            var b = renderers[0].bounds;
            for (int i = 1; i < renderers.Length; i++)
            {
                b.Encapsulate(renderers[i].bounds);
            }
            return b;
        }
    }
}
#endif
