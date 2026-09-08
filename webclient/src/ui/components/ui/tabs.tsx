import { Tabs as TabsPrimitive } from "@base-ui/react/tabs";
import { cn } from "./cn";
import "./ui.css";

/** shadcn/ui Tabs (Base UI): Tabs / TabsList (default | line) / TabsTrigger / TabsContent */
function Tabs({ className, orientation = "horizontal", ...props }: TabsPrimitive.Root.Props) {
  return <TabsPrimitive.Root data-slot="tabs" data-orientation={orientation} orientation={orientation} className={cn("ui-tabs", className as string)} {...props} />;
}

function TabsList({ className, variant = "default", ...props }: TabsPrimitive.List.Props & { variant?: "default" | "line" }) {
  return <TabsPrimitive.List data-slot="tabs-list" data-variant={variant} className={cn("ui-tabs-list", className as string)} {...props} />;
}

function TabsTrigger({ className, ...props }: TabsPrimitive.Tab.Props) {
  return <TabsPrimitive.Tab data-slot="tabs-trigger" className={cn("ui-tabs-trigger", className as string)} {...props} />;
}

function TabsContent({ className, ...props }: TabsPrimitive.Panel.Props) {
  return <TabsPrimitive.Panel data-slot="tabs-content" className={cn("ui-tabs-content", className as string)} {...props} />;
}

export { Tabs, TabsList, TabsTrigger, TabsContent };
