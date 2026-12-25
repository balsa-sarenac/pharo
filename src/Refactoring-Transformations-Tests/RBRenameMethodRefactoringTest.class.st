Class {
	#name : 'RBRenameMethodRefactoringTest',
	#superclass : 'RBAbstractTransformationTest',
	#category : 'Refactoring-Transformations-Tests-Test',
	#package : 'Refactoring-Transformations-Tests',
	#tag : 'Test'
}

{ #category : 'helpers' }
RBRenameMethodRefactoringTest >> define: aName under: aSuperclassName methods: sources [

	| class |
	model defineClass: [ :aBuilder |
			aBuilder
				superclass: (model classNamed: aSuperclassName);
				name: aName;
				package: 'Refactoring-DataForTesting' ].
	class := model classNamed: aName.
	sources do: [ :each | class compile: each classified: 'test data' ].
	^ class
]

{ #category : 'helpers' }
RBRenameMethodRefactoringTest >> failedConditionsOfRename [
	"Rename #renOld to #renNew. All the implementors of #renOld are renamed, whatever the class given."

	^ (ReRenameMethodRefactoring
		   model: model
		   renameMethod: self oldSelector
		   in: (model classNamed: #RenA)
		   to: #renNew
		   permutation: #(  )) failedBreakingChangePreconditions
]

{ #category : 'helpers' }
RBRenameMethodRefactoringTest >> oldSelector [
	"Built in two parts: the model covers the whole image, so a literal symbol here would be a reference to the renamed method."

	^ ('ren' , 'Old') asSymbol
]

{ #category : 'tests - failures' }
RBRenameMethodRefactoringTest >> testFailureExistingSelector [
		
	| refactoring |
	refactoring := ReRenameMethodRefactoring renameMethod: #checkClass: in: RBBasicLintRuleTestData to: #runOnEnvironment: permutation: (1 to: 1).

	self
		should: [ refactoring generateChanges ]
		raise: RBRefactoringWarning 
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureBySelfSendInSuperclass [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assert: (failed first errorString includesSubstring: 'RenA>>#test')
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureBySelfSendInSubclassOfCapturingClass [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenC under: #RenB methods: #( 'test ^ self renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenB )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureBySuperSendBelowCapturingClass [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenC under: #RenB methods: #( 'test ^ super renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenB )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureInGrandchild [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #(  ).
	self define: #RenC under: #RenB methods: #( 'renNew ^ 2' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenC ).
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenC )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureWithUnknownReceiver [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenClient under: #Object methods: #( 'test: x ^ x renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assertEmpty: failed first certainSenders.
	self assert: (failed first errorString includesSubstring: 'RenB inherits #renOld')
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureWithSelectorAsSymbol [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenClient under: #Object methods: #( 'test: x ^ x perform: #renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB ).
	self assertEmpty: failed first certainSenders.
	self assert: (failed first errorString includesSubstring: 'RenB inherits #renOld')
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureRaisesWarning [

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self
		should: [
			(ReRenameMethodRefactoring
				 model: model
				 renameMethod: self oldSelector
				 in: (model classNamed: #RenA)
				 to: #renNew
				 permutation: #(  )) generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testNoCaptureWithoutSenders [

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self assertEmpty: self failedConditionsOfRename
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testNoCaptureBySelfSendInUnrelatedClass [

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenOther under: #Object methods: #( 'renOld ^ 3' 'test ^ self renOld' ).
	self assertEmpty: self failedConditionsOfRename
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testNoCaptureBySuperSendInCapturingClass [

	"super renOld in RenB still finds the renamed method in RenA."

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' 'test ^ super renOld' ).
	self assertEmpty: self failedConditionsOfRename
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testNoCaptureWhenSendersMethodIsOverridden [

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' 'test ^ 3' ).
	self assertEmpty: self failedConditionsOfRename
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testNoCaptureWhenOverrideHasNoNewSelectorAround [

	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #(  ).
	self define: #RenC under: #RenB methods: #( 'renOld ^ 2' ).
	self assertEmpty: self failedConditionsOfRename
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testSubclassDefiningBothSelectors [

	"RenB>>renOld would replace RenB>>renNew."

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #( 'renOld ^ 2' 'renNew ^ 3' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReUpToRootDoesNotDefinesMethod.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenB )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testOverrideBelowCapturingClass [

	"RenB captures the calls to RenA>>renOld, and the renamed RenC>>renOld overrides RenB>>renNew."

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' 'test ^ self renOld' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenC under: #RenB methods: #( 'renOld ^ 3' ).
	failed := self failedConditionsOfRename.
	self assert: (failed collect: [ :each | each class ]) equals: {
			ReSubclassesDontCaptureRenamedMethodCondition.
			ReUpToRootDoesNotDefinesMethod }.
	self assert: (failed collect: [ :each | each violators first name ]) asArray equals: #( RenB RenC )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureBySelfSendOnlyInClosestCapturingClass [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenC under: #RenB methods: #( 'renNew ^ 3' ).
	self define: #RenD under: #RenC methods: #( 'test ^ self renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenC )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureBySuperSendOnlyInClosestCapturingClass [

	| failed |
	self define: #RenA under: #Object methods: #( 'renOld ^ 1' ).
	self define: #RenB under: #RenA methods: #( 'renNew ^ 2' ).
	self define: #RenC under: #RenB methods: #( 'renNew ^ 3' ).
	self define: #RenD under: #RenC methods: #( 'test ^ super renOld' ).
	failed := self failedConditionsOfRename.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first violators collect: [ :each | each name ]) hasSameElements: #( RenC )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureOfMethodFromTraitUsedByTrait [

	"RBTDummyUser is a trait that uses RBTDummy, and RBClassUsingTraitOfTrait uses RBTDummyUser."

	| failed |
	self define: #RenB under: #RBClassUsingTraitOfTrait methods: #( 'renNew ^ 2' 'test ^ self methodFromTrait' ).
	failed := (ReRenameMethodRefactoring
		           model: model
		           renameMethod: #methodFromTrait
		           in: (model classNamed: #RBTDummy)
		           to: #renNew
		           permutation: #(  )) failedBreakingChangePreconditions.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenB )
]

{ #category : 'tests - capture by a subclass' }
RBRenameMethodRefactoringTest >> testCaptureOfMethodFromTrait [
	"RBTDummy defines #methodFromTrait and RBClassUsingSharedPoolForTestData uses it."

	| failed |
	self define: #RenB under: #RBClassUsingSharedPoolForTestData methods: #( 'renNew ^ 2' 'test ^ self methodFromTrait' ).
	failed := (ReRenameMethodRefactoring
		           model: model
		           renameMethod: #methodFromTrait
		           in: (model classNamed: #RBTDummy)
		           to: #renNew
		           permutation: #(  )) failedBreakingChangePreconditions.
	self assert: failed size equals: 1.
	self assert: failed first class equals: ReSubclassesDontCaptureRenamedMethodCondition.
	self assertCollection: (failed first certainSenders keys collect: [ :each | each name ]) hasSameElements: #( RenB )
]
