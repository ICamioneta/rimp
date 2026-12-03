use std::{env, fs};

mod ast;
mod eval;
mod parser;
mod store;
mod tokens;
mod types;

use ast::*;
use eval::*;
use store::*;
use types::*;

fn main() {

    // file input
    let args: Vec<String> = env::args().collect();
    if args.len() == 1 {
        eprintln!("file argument required");
        std::process::exit(1);
    }

    let code = match fs::read_to_string(&args[1]) {
        Ok(file) => file,
        Err(err) => {
            eprintln!("{}: {}", args[1], err);
            std::process::exit(1);
        }
    };

    // store and i/o preparation
    let mut store = Store::new();
    let in_stack = StackLoc(String::from("in"));
    let out_stack = StackLoc(String::from("out"));

    // input stack
    let in_vec = Vec::from_iter(args[2..].iter().cloned());
    for value in in_vec {
        let num = match value.parse() {
            Ok(val) => val,
            Err(err) => {
                eprintln!("invalid input {:?}: {}", value, err);
                std::process::exit(1);
            }
        };
        store.push_stack_loc(&in_stack, Num(num));
    }

    // code interpreting
    let com: Com = match parser::parse(&code) {
        Ok(ast) => ast,
        Err(err) => {
            eprintln!("parse error: {:?}", err);
            std::process::exit(1);
        }
    };
    if let Err(err) = eval_com(&com, &mut store) {
        eprintln!("runtime error: {}", err);
        std::process::exit(1);
    }

    // output
    store.clean();
    #[cfg(debug_assertions)]
    println!("{}", &store.print());

    let mut output = Vec::<String>::new();
    loop {
        let num = match store.pop_stack_loc(&out_stack) {
            Some(val) => val.0.to_string(),
            None => {
                break;
            }
        };
        output.push(num);
    }

    output.reverse();

    println!("{}", output.join(" "));
}
