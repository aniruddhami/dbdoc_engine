import { dbdoc_engine } from "controllers/application";
import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading";
import ChartController from "./chart_controller"
import DbdocAccordionController from "./dbdoc_accordion_controller"

dbdoc_engine.register("chart", ChartController)
dbdoc_engine.register("dbdoc-accordion", DbdocAccordionController)

eagerLoadControllersFrom("controllers", dbdoc_engine);