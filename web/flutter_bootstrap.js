{{flutter_js}}
{{flutter_build_config}}

const statusNode = document.getElementById('exo-boot-status');

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    if (statusNode) {
      statusNode.textContent = 'CONECTANDO ÀS VEIAS DA TERRA 3021...';
    }
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();

    const bootLoader = document.getElementById('exo-boot-loader');
    if (bootLoader) {
      requestAnimationFrame(function () {
        bootLoader.style.opacity = '0';
        setTimeout(function () {
          bootLoader.remove();
        }, 430);
      });
    }
  }
});
