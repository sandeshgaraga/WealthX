{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load({
  onEntrypointLoaded: async (init) => {
    const engine = await init.initializeEngine({
      hostElement: document.getElementById('flutter'),
      canvasKitVariant: 'chromium',
      ...(window.SimConfig || {}),
    });
    await engine.runApp();
    window.SimDevice.ready();
  },
});
