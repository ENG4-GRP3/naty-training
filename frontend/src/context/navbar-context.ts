import { createContextId, type Signal } from "@builder.io/qwik";

export const NavbarContext = createContextId<Signal<boolean>>("navbar-context");