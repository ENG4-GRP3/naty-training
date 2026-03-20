/** @jsxImportSource react */
import { qwikify$ } from "@builder.io/qwik-react";
import { Button, TextField } from "@mui/material";

// Example of Qwikified MUI components
// Export your MUI components wrapped in qwikify$() here
export const MUIButton = qwikify$(Button);
export const MUITextField = qwikify$(TextField);
