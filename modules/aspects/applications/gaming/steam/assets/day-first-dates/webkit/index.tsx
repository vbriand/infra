// Each web page Steam opens (the Store, the Community) has a context of its own.
import { patchDateFormatting } from "../src/day-first-dates";

export default async function WebkitMain() {
  patchDateFormatting(window);
}
