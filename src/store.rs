use crate::types::*;
use std::collections::HashMap;

#[derive(Default)]
pub struct Store {
    loc: HashMap<Loc, Num>,
    stack_loc: HashMap<StackLoc, Vec<Num>>,
}

impl Store {
    pub fn new() -> Self {
        Self::default()
    }
    pub fn get_loc(&mut self, label: &Loc) -> &mut Num {
        self.loc.entry(label.clone()).or_insert(Num(0))
    }
    #[allow(dead_code)]
    pub fn copy_stack_loc(&self, label: &StackLoc) -> Vec<Num> {
        self.stack_loc.get(label).cloned().unwrap_or_default()
    }
    pub fn push_stack_loc(&mut self, label: &StackLoc, value: Num) {
        self.stack_loc.entry(label.clone()).or_default().push(value);
    }
    pub fn pop_stack_loc(&mut self, label: &StackLoc) -> Option<Num> {
        self.stack_loc.get_mut(label)?.pop()
    }
    pub fn clean(&mut self) {
        self.loc.retain(|_key, value| *value != Num(0));
        self.stack_loc
            .retain(|_key, value: &mut Vec<_>| !value.is_empty());
    }
    pub fn print(&self) -> String {
        let mut out = String::new();

        let mut locs: Vec<_> = self.loc.iter().collect();
        locs.sort_by(|a, b| a.0.0.cmp(&b.0.0));
        for (label, value) in locs {
            out.push_str(&format!(" |{}: {}", label.0, value.0));
        }
        out.push_str("\n");

        let mut stacks: Vec<_> = self.stack_loc.iter().collect();
        stacks.sort_by(|a, b| a.0.0.cmp(&b.0.0));
        for (label, values) in stacks {
            let vals: Vec<String> = values.iter().map(|v| v.0.to_string()).collect();
            out.push_str(&format!("{}: {}\n", label.0, vals.join(" ")));
        }
        out
    }
}
