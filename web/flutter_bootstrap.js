{{flutter_js}}
{{flutter_build_config}}

// Always use the single "full" CanvasKit build (works in Safari and Chrome),
// so only one renderer has to be stored on the phone for offline use.
_flutter.loader.load({
  config: {
    canvasKitVariant: "full",
  },
});
