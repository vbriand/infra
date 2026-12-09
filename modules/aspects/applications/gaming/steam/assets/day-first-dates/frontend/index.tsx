// Steam's own windows (Library, Friends, ...) all run in this one context.
import { patchDateFormatting } from "../src/day-first-dates";

export default async function PluginMain() {
  patchDateFormatting(window);
}
