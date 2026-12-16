// Cross-desktop theme and appearance definitions for Clipora.
// Deliberately free of QML imports so it can be verified with Node tests.

var PALETTES = {
  dark: {
    id: "dark",
    name: "Dark Slate",
    background: "#16181c",
    card: "#1e2228",
    surface: "#262b33",
    text: "#f0f2f5",
    subtle: "#8b949e",
    border: "#30363d",
    selectedBg: "#2d333b",
    scrim: "#000000",
    defaultAccent: "#89b4fa"
  },
  oled: {
    id: "oled",
    name: "OLED Black",
    background: "#000000",
    card: "#0d0f12",
    surface: "#171a1f",
    text: "#ffffff",
    subtle: "#7d8590",
    border: "#26292e",
    selectedBg: "#1f2329",
    scrim: "#000000",
    defaultAccent: "#58a6ff"
  },
  light: {
    id: "light",
    name: "Clean Light",
    background: "#f6f8fa",
    card: "#ffffff",
    surface: "#eaeef2",
    text: "#1f2328",
    subtle: "#656d76",
    border: "#d0d7de",
    selectedBg: "#e7ecf0",
    scrim: "#000000",
    defaultAccent: "#0969da"
  },
  catppuccin: {
    id: "catppuccin",
    name: "Catppuccin Mocha",
    background: "#181825",
    card: "#1e1e2e",
    surface: "#313244",
    text: "#cdd6f4",
    subtle: "#a6adc8",
    border: "#45475a",
    selectedBg: "#313244",
    scrim: "#11111b",
    defaultAccent: "#cba6f7"
  },
  nord: {
    id: "nord",
    name: "Nord Frost",
    background: "#242933",
    card: "#2e3440",
    surface: "#3b4252",
    text: "#eceff4",
    subtle: "#d8dee9",
    border: "#434c5e",
    selectedBg: "#3b4252",
    scrim: "#1b1f27",
    defaultAccent: "#88c0d0"
  },
  dracula: {
    id: "dracula",
    name: "Dracula",
    background: "#1e1f29",
    card: "#282a36",
    surface: "#383a59",
    text: "#f8f8f2",
    subtle: "#6272a4",
    border: "#44475a",
    selectedBg: "#383a59",
    scrim: "#14151c",
    defaultAccent: "#bd93f9"
  }
}

var ACCENTS = {
  default: { id: "default", name: "Theme Accent", hex: "" },
  purple:  { id: "purple",  name: "Purple",       hex: "#cba6f7" },
  blue:    { id: "blue",    name: "Blue",         hex: "#89b4fa" },
  teal:    { id: "teal",    name: "Teal",         hex: "#88c0d0" },
  green:   { id: "green",   name: "Green",        hex: "#a6e3a1" },
  amber:   { id: "amber",   name: "Amber",        hex: "#f9e2af" },
  coral:   { id: "coral",   name: "Coral",        hex: "#f38ba8" }
}

var THEME_OPTIONS = [
  { val: "system",     label: "System" },
  { val: "dark",       label: "Dark" },
  { val: "oled",       label: "OLED" },
  { val: "light",      label: "Light" },
  { val: "catppuccin", label: "Catppuccin" },
  { val: "nord",       label: "Nord" },
  { val: "dracula",    label: "Dracula" }
]

var ACCENT_OPTIONS = [
  { val: "default", label: "Default", hex: "" },
  { val: "purple",  label: "Purple",  hex: "#cba6f7" },
  { val: "blue",    label: "Blue",    hex: "#89b4fa" },
  { val: "teal",    label: "Teal",    hex: "#88c0d0" },
  { val: "green",   label: "Green",   hex: "#a6e3a1" },
  { val: "amber",   label: "Amber",   hex: "#f9e2af" },
  { val: "coral",   label: "Coral",   hex: "#f38ba8" }
]

function resolvePalette(themeKey, isSystemDark) {
  var k = String(themeKey || "dark").toLowerCase()
  if (k === "system") {
    return isSystemDark === false ? PALETTES.light : PALETTES.dark
  }
  return PALETTES[k] || PALETTES.dark
}

function resolveAccent(accentKey, palette, systemAccentHex) {
  var k = String(accentKey || "default").toLowerCase()
  if (k === "default") {
    if (systemAccentHex && typeof systemAccentHex === "string" && systemAccentHex.indexOf("#") === 0) {
      return systemAccentHex
    }
    return palette && palette.defaultAccent ? palette.defaultAccent : "#89b4fa"
  }
  if (ACCENTS[k]) {
    return ACCENTS[k].hex
  }
  return palette && palette.defaultAccent ? palette.defaultAccent : "#89b4fa"
}

function resolveColors(appearance, isSystemDark, systemAccentHex) {
  var app = (appearance && typeof appearance === "object") ? appearance : {}
  var pal = resolvePalette(app.theme, isSystemDark)
  var acc = resolveAccent(app.accentColor, pal, systemAccentHex)

  return {
    id: pal.id,
    name: pal.name,
    isDark: pal.id !== "light",
    background: pal.background,
    card: pal.card,
    surface: pal.surface,
    text: pal.text,
    subtle: pal.subtle,
    border: pal.border,
    selectedBg: pal.selectedBg,
    scrim: pal.scrim,
    accent: acc
  }
}

if (typeof module !== "undefined") {
  module.exports = {
    PALETTES: PALETTES,
    ACCENTS: ACCENTS,
    THEME_OPTIONS: THEME_OPTIONS,
    ACCENT_OPTIONS: ACCENT_OPTIONS,
    resolvePalette: resolvePalette,
    resolveAccent: resolveAccent,
    resolveColors: resolveColors
  }
}

// ESM Exports for GJS / GNOME 45+
export {
  PALETTES,
  ACCENTS,
  THEME_OPTIONS,
  ACCENT_OPTIONS,
  resolvePalette,
  resolveAccent,
  resolveColors
};
