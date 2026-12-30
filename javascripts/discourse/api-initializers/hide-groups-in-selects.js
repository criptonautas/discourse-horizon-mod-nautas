import { apiInitializer } from "discourse/lib/api";

// The groups main.scss hides in select-kit rows, for the new select controls. Filtered
// here rather than with CSS so the list's height and announced count stay right.
const HIDDEN_GROUPS = ["tl0", "tl2", "tl3", "tl4", "moderadores", "admins"];

export default apiInitializer((api) => {
  api.registerValueTransformer("d-select-extensions", ({ value: selects }) => {
    selects.forAll((spec) => {
      spec.content((options) =>
        options.filter(({ record }) => !HIDDEN_GROUPS.includes(record?.name))
      );
    });
  });
});
