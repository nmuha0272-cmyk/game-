using System.IO;
using UnityEditor;
using UnityEngine;

// Gives the Creep's files the right import settings by itself (animations on,
// bump map marked as a bump map...), so you don't have to click anything.
namespace Deepwell.EditorTools
{
    public class SZCreepImport : AssetPostprocessor
    {
        public const string Folder = "Assets/Resources/Creep/";
        const string Model = Folder + "Creep.fbx";

        void OnPreprocessModel()
        {
            if (assetPath != Model) return;
            var importer = (ModelImporter)assetImporter;
            importer.animationType = ModelImporterAnimationType.Legacy;
            importer.importAnimation = true;
            importer.materialImportMode = ModelImporterMaterialImportMode.None;  // SZCreep.cs makes its skin
            importer.importCameras = false;
            importer.importLights = false;
        }

        void OnPreprocessTexture()
        {
            if (!assetPath.StartsWith(Folder)) return;
            var importer = (TextureImporter)assetImporter;
            var name = Path.GetFileNameWithoutExtension(assetPath);
            importer.maxTextureSize = 2048;
            if (name == "creep_normal") importer.textureType = TextureImporterType.NormalMap;
            else importer.sRGBTexture = name == "creep_albedo" || name == "creep_color" || name == "creep_eyes";
        }

        // If the files came in before this script did, import them once more.
        [InitializeOnLoadMethod]
        static void CheckOnLoad()
        {
            EditorApplication.delayCall += () =>
            {
                if (EditorApplication.isPlayingOrWillChangePlaymode) return;
                var importer = AssetImporter.GetAtPath(Model) as ModelImporter;
                if (importer != null && importer.animationType != ModelImporterAnimationType.Legacy) Fix();
            };
        }

        [MenuItem("Deepwell/Fix the Creep Import")]
        public static void Fix()
        {
            if (!File.Exists(Model))
            {
                Debug.LogWarning("Deepwell: there's no Creep model at " + Model + ". Put the Creep folder in Assets/Resources first.");
                return;
            }
            AssetDatabase.ImportAsset(Folder.TrimEnd('/'), ImportAssetOptions.ImportRecursive | ImportAssetOptions.ForceUpdate);
            Debug.Log("Deepwell: the Creep is ready. Press Play.");
        }
    }
}
