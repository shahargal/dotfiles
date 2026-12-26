// The layout props to use with this theme: on a light one, the `light` prop's values over the rest
// (its `colors` one by one). Ours, not upstream's; the same file is in each mod that has a `light` prop.
export function isLight(theme) {
  const m = /^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})/i.exec(theme?.background ?? "");
  return !!m && 0.299 * parseInt(m[1], 16) + 0.587 * parseInt(m[2], 16) + 0.114 * parseInt(m[3], 16) > 128;
}

export function themedProps(raw, theme) {
  const light = raw?.light;
  if (!light || typeof light !== "object" || !isLight(theme)) return raw;
  return { ...raw, ...light, colors: { ...raw.colors, ...light.colors } };
}
