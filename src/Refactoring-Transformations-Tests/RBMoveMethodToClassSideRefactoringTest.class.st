Class {
	#name : 'RBMoveMethodToClassSideRefactoringTest',
	#superclass : 'RBAbstractTransformationTest',
	#category : 'Refactoring-Transformations-Tests-Test',
	#package : 'Refactoring-Transformations-Tests',
	#tag : 'Test'
}

{ #category : 'tests' }
RBMoveMethodToClassSideRefactoringTest >> testCompositeMoveWarnsOnceAboutExistingMethod [
	"Moving m1 and m2 together, with m2 already on the class side: only the step that moves m2 warns, and collecting its warning does not stop the composite"

	| composite metaclass |
	metaclass := model classNamed: RBClassDataForRefactoringTest name , ' class'.
	metaclass compile: 'threeElementPoint ^ self new' classified: { #example }.
	composite := ReCompositeRefactoring new
		model: model;
		refactorings: ({ RBClassDataForRefactoringTest >> #caller. RBClassDataForRefactoringTest >> #threeElementPoint } collect: [ :m |
			ReMoveMethodToClassSideRefactoring model: model method: m class: m origin ]).
	self assert: composite failedBreakingChangePreconditions size equals: 1.
	model collectWarningsDuring: [ composite generateChanges ].
	self assert: model warnings size equals: 1.
	self assert: (metaclass directlyDefinesMethod: #caller)
]

{ #category : 'tests' }
RBMoveMethodToClassSideRefactoringTest >> testExecuteStopsAtTheWarningBeforeApplyingAnything [
	"The changes are ready in the model when the warning is signaled, but the system is not changed yet"

	| refactoring |
	(model classNamed: RBClassDataForRefactoringTest name , ' class') compile: 'threeElementPoint ^ self new' classified: { #example }.
	refactoring := ReMoveMethodToClassSideRefactoring
		               model: model
		               method: RBClassDataForRefactoringTest >> #threeElementPoint
		               class: RBClassDataForRefactoringTest.
	self should: [ refactoring execute ] raise: RBRefactoringWarning.
	self assert: model warnings size equals: 1.
	self assert: (RBClassDataForRefactoringTest includesSelector: #threeElementPoint)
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
