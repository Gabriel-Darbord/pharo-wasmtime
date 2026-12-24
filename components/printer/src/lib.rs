//! The component `printer.wasm`: it prints the values that it gets, see `wit/printer.wit`.

use exports::pharo_wasmtime::printer::values::{Guest, Value};

wit_bindgen::generate!({ world: "printer" });

struct Printer;

impl Guest for Printer {
    fn print(values: Vec<Value>) -> Vec<String> {
        values
            .iter()
            .map(|value| format!("{value:?}").escape_default().to_string())
            .collect()
    }

    fn give_back(values: Vec<Value>) -> Vec<Value> {
        values
    }
}

export!(Printer);
