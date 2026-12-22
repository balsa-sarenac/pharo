Extension { #name : 'OCMethodNode' }

{ #category : '*Refactoring-Core' }
OCMethodNode >> addSelfReturn [
	^ body addSelfReturn
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> extractSubtreeWith: aSourceCode [
	| extractedTree |
	extractedTree := self parserClass
		parseExpression: aSourceCode
		onError: [ :string :pos | ^ nil ].
	extractedTree ifNil: [ ^ nil ].
	(extractedTree isSequence and: [ extractedTree statements isEmpty ])
		ifTrue: [ ^ nil ].
	extractedTree := extractedTree isSequence
		ifTrue:
			[ OCParseTreeSearcher treeMatchingStatements: aSourceCode in: self ]
		ifFalse:
			[ OCParseTreeSearcher treeMatching: aSourceCode in: self ].	"or: [aTree isReturn]"
	^ extractedTree
		"ifNotNil: [ extractedTree parent: (self parentOfSubtree: extractedTree) ]"
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> extractableNodesIn: anInterval [

	| nodes |
	nodes := self nodesSelectedBy: anInterval.
	nodes ifEmpty: [ ^ nodes ].
	(self selection: anInterval onlyAddsDelimitersTo: nodes) ifFalse: [ ^ #(  ) ].
	^ nodes
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> isVariableDeclaration: aNode [

	| parent |
	parent := aNode parent.
	parent ifNil: [ ^ false ].
	(parent isSequence and: [ parent temporaries identityIncludes: aNode ]) ifTrue: [ ^ true ].
	^ parent isBlock and: [ parent arguments identityIncludes: aNode ]
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> latestUseOfVariableNamed: aSymbol [

	| matcher block |
	matcher := OCParseTreeSearcher new.
	block := [ :aNode :answer | aNode ].

	matcher
		matches: aSymbol do: block;
		matchesArgument: aSymbol do: block.
	^ matcher executeTree: self initialAnswer: nil
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> nodesSelectedBy: anInterval [

	| node sequence |
	node := body whichNodeIsContainedBy: anInterval.
	(node isNotNil and: [ self isVariableDeclaration: node ]) ifTrue: [ ^ #(  ) ].
	(node isNil or: [ node isSequence ]) ifFalse: [ ^ { node } ].
	sequence := body withAllChildren
		detect: [ :each |
			each isSequence and: [
				(each statements anySatisfy: [ :statement | statement containedBy: anInterval ]) and: [
					each statements allSatisfy: [ :statement |
						(statement containedBy: anInterval) or: [ (statement intersectsInterval: anInterval) not ] ] ] ] ]
		ifNone: [ ^ #(  ) ].
	^ sequence statements select: [ :statement | statement containedBy: anInterval ]
]

{ #category : '*Refactoring-Core' }
OCMethodNode >> selection: anInterval onlyAddsDelimitersTo: nodes [

	| first last declaration |
	first := nodes first start.
	last := nodes last stop.
	declaration := (nodes first parent isSequence and: [ nodes first parent leftBar isNotNil ])
		ifTrue: [ nodes first parent leftBar to: nodes first parent rightBar ]
		ifFalse: [ #(  ) ].
	^ (anInterval reject: [ :index | (index between: first and: last) or: [ declaration includes: index ] ])
		  allSatisfy: [ :index |
			  (index between: 1 and: source size) and: [
				  (source at: index) isSeparator or: [
					  ('().' includes: (source at: index)) or: [ self offsetIsComment: index ] ] ] ]
]
