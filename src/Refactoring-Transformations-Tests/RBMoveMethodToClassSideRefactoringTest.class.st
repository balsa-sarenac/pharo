Class {
	#name : 'RBMoveMethodToClassSideRefactoringTest',
	#superclass : 'RBAbstractTransformationTest',
	#category : 'Refactoring-Transformations-Tests-Test',
	#package : 'Refactoring-Transformations-Tests',
	#tag : 'Test'
}

{ #category : 'instance creation' }
RBMoveMethodToClassSideRefactoringTest >> conflictingMoves [
	"Two refactorings that share the model, each moving a method that the class side already defines"

	| metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'caller ^ self new' classified: { #example }.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	^ { RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
		  ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testAbandonedRefactoringKeepsNoWarning [

	self should: [ self conflictingMoves first generateChanges ] raise: RBRefactoringWarning.
	self assertEmpty: model warnings
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeWarningsAreKeptOnceInTheModel [
	"The composite reports both conflicts, then each move reports its own again"

	| moves signaled |
	moves := self conflictingMoves.
	signaled := 0.
	[ (ReCompositeRefactoring new
		  model: model;
		  refactorings: moves) generateChanges ]
		on: RBRefactoringWarning
		do: [ :warning |
			signaled := signaled + 1.
			warning resume ].
	self assert: signaled equals: 3.
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves.
	self assert: (model warnings allSatisfy: [ :each | each failedPreconditions size = 1 ])
]

{ #category : 'tests' }
RBMoveMethodToClassSideRefactoringTest >> testFailureCompositeMoveDetectsExistingMethodUpFront [
	"Moving m1 and m2 together, with m2 already on the class side: the conflict is found before any change and nothing is moved, not even m1"

	| composite metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	composite := ReCompositeRefactoring new
		model: model;
		refactorings: ({ RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
			ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]).
	self assert: composite failedBreakingChangePreconditions size equals: 1.
	self should: [ composite generateChanges ] raise: RBRefactoringWarning.
	self deny: (metaclass directlyDefinesMethod: #caller).
	self assert: ((model classNamed: RBClassDataForRefactoringTest name) directlyDefinesMethod: #caller)
]

{ #category : 'tests - failures' }
RBMoveMethodToClassSideRefactoringTest >> testFailureExistsMethodInClassSide [

	| method aMetaClass refactoring |
	method := RBClassDataForRefactoringTest >> ('threeElement' , 'Point') asSymbol.
	refactoring := ReMoveMethodToClassSideRefactoring
		               method: method
		               class: RBClassDataForRefactoringTest.
	model := refactoring model.
	
	aMetaClass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	
	aMetaClass
		compile: 'threeElementPoint ^ self new'
		classified: { #example }.

	self 
		should: [ refactoring checkBreakingChangePreconditions ]
		raise: RBRefactoringWarning
]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testIndependentRefactoringsKeepTheirWarningsInTheSharedModel [

	| moves |
	moves := self conflictingMoves.
	moves do: [ :each | self proceedThroughWarning: [ each generateChanges ] ].
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves
]

{ #category : 'tests - failures' }
RBMoveMethodToClassSideRefactoringTest >> testMoveMethodToClassSideIsOk [

	| method refactoring changes |
	method := RBClassDataForRefactoringTest >> ('threeElement' , 'Point') asSymbol.
	refactoring := ReMoveMethodToClassSideRefactoring
		               method: method
		               class: RBClassDataForRefactoringTest.
	changes := refactoring generateChanges changes.
	self assert: changes size equals: 3
	

]

{ #category : 'tests - warnings' }
RBMoveMethodToClassSideRefactoringTest >> testUpFrontCompositeWarningsNameTheRefactoringThatFailed [

	| moves signaled |
	moves := self conflictingMoves.
	signaled := OrderedCollection new.
	[ (ReUpFrontPreconditionCheckingCompositeRefactoring new
		  model: model;
		  refactorings: moves) generateChanges ]
		on: RBRefactoringWarning
		do: [ :warning |
			signaled add: warning.
			warning resume ].
	self assert: signaled size equals: 1.
	self assert: signaled first failedPreconditions size equals: 2.
	self assert: (model warnings collect: [ :each | each refactoring ]) asArray equals: moves.
	self assert: (model warnings collect: [ :each | each messageText ]) asSet size equals: 1
]
