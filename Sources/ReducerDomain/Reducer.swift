//
//  Reducer.swift
//  ReduxCore
//
//  Created by Илья Шаповалов on 06.07.2025.
//

import Foundation

nonisolated
public struct Reducer<State, Action>: ReducerDomain {
    
    @usableFromInline
    let reducer: (inout State, Action) -> Void
    
    @inlinable
    public init(_ reduce: @escaping (inout State, Action) -> Void) {
        self.reducer = reduce
    }
    
    @inlinable
    public init(_ reducer: some ReducerDomain<State, Action>) {
        self.init(reducer.reduce)
    }
    
    @inlinable
    public func reduce(_ state: inout State, action: Action) {
        reducer(&state, action)
    }
}

//@dynamicMemberLookup
public struct Prism<Root, Value>: Sendable {
    public let extract: @Sendable (Root) -> Value?
    
    @inlinable
    public init(extract: @escaping @Sendable (Root) -> Value?) {
        self.extract = extract
    }
    
//    subscript<T>(dynamicMember keyPath: KeyPath<Value, T>) -> Prism<Root, T> {
//        Prism<Root, T>(
//            extract: { extract($0)?[keyPath: keyPath] },
//            embed: { added in
//                extract(<#T##Root#>)
//            }
//        )
//    }
}

nonisolated
public struct ChildReducer<State, Action, Child: ReducerDomain>: ReducerDomain {
    @usableFromInline
    let statePath: WritableKeyPath<State, Child.State>
    
    @usableFromInline
    let prism: Prism<Action, Child.Action>
        
    @usableFromInline
    let reducer: Child
    
    @inlinable
    public init(
        state: WritableKeyPath<State, Child.State>,
        prism: Prism<Action, Child.Action>,
        @ReducerCombine<Child.State, Child.Action> reducer: () -> Child
    ) {
        self.statePath = state
        self.prism = prism
        self.reducer = reducer()
    }
    
    @inlinable
    public func reduce(_ state: inout State, action: Action) {
        guard let childAction = prism.extract(action) else { return }
        reducer.reduce(&state[keyPath: statePath], action: childAction)
    }
}
