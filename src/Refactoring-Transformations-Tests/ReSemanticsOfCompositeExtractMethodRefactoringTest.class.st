Class {
	#name : 'ReSemanticsOfCompositeExtractMethodRefactoringTest',
	#superclass : 'RBAbstractTransformationTest',
	#instVars : [
		'class'
	],
	#category : 'Refactoring-Transformations-Tests-Test',
	#package : 'Refactoring-Transformations-Tests',
	#tag : 'Test'
}

{ #category : 'private - testing' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> extractSource: sourceToExtract fromSource: source withNewSelector: newSelector [

	| method |
	method := class compile: source classified: '#test data'.

	^ ReCompositeExtractMethodRefactoring new
		  model: model;
		  extractSource: sourceToExtract
		  from: method selector
		  to: newSelector
		  in: class name
]

{ #category : 'private - testing' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> extractSource: sourceToExtract startingAt: start fromSource: source withNewSelector: newSelector [

	| method |
	method := class compile: source classified: '#test data'.

	^ ReCompositeExtractMethodRefactoring new
		  model: model;
		  extractInterval: (start to: start + sourceToExtract size - 1)
		  from: method selector
		  to: newSelector
		  in: class name
]

{ #category : 'running' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> setUp [

	| package |
	super setUp.
	package := RBPackageEnvironment packageName: 'Refactoring-DataForTesting'.
	model := RBNamespace onEnvironment: package.
	model defineClass: [ :aBuilder | 
		aBuilder
			superclass: Object;
			name: #ReClassForTesting;
			slots: { #instVar . #instVar2 };
			package: 'Refactoring-DataForTesting'].
	class := model classNamed: 'ReClassForTesting'
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testArgumentIsNotUsedInExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := instVar + 1' 
fromSource: 'm: arg
		| a |
		a := instVar + 1.
		^ a'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar + 1.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m:)
		equals: (self parseMethod: 'm: arg
				| a |
				a := self extractedMethod.
				^ a')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testArgumentUsedInExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := arg + 1' 
fromSource: 'm: arg
		| a |
		a := arg + 1.
		^ a'
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: arg 
					| a |
					a := arg + 1.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m:)
		equals: (self parseMethod: 'm: arg
				| a |
				a := self extractedMethod: arg.
				^ a')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testBeginningExpressionsOfASequenceGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'self foo. self bar.' 
fromSource: 'm 
		self foo.
		self bar.
		self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod self foo. ^ self bar.').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm self extractedMethod. self end')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testBeginningExpressionsOfASequenceGotExtracted2 [

	| transformation |
	transformation := self 
extractSource: 'self bar.
		self end.' 
fromSource: 'm 
		self foo.
		self bar.
		self end.
		self zoo'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: ' extractedMethod

	self bar.
	^ self end').
		
	self 
		assert: (class parseTreeForSelector: #m) 
		equals: (self parseMethod: 'm

	self foo.
	self extractedMethod.
	self zoo')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testCompleteSequenceGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'self foo. self bar. self end' 
fromSource: 'm 
		self foo.
		self bar.
		self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod self foo. self bar. ^ self end').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm self extractedMethod')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockAssigningTempUsedOutsideExpectFailure [

	| transformation |
	transformation := self 
extractSource: '[ :e | a := e ]' 
fromSource: 'm 
		| a |
		instVar do: [ :e | a := e ].
		^ a'
withNewSelector: #extractedMethod.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringError.
	self deny: (class directlyDefinesMethod: #extractedMethod)
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockInLoopBodyReadingTempAssignedInLoopConditionExpectWarning [

	| transformation |
	transformation := self 
extractSource: '[ a ]' 
fromSource: 'm 
		| a |
		a := 0.
		[ a := a + 1. a < 3 ] whileTrue: [ instVar add: [ a ] ].
		^ a'
withNewSelector: #extractedMethod:.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockReadingTempAssignedAfterItExpectWarning [

	| transformation |
	transformation := self 
extractSource: '[ a < instVar ]' 
fromSource: 'm 
		| a |
		a := 0.
		[ a < instVar ] whileTrue: [ a := a + 1 ].
		^ a'
withNewSelector: #extractedMethod:.

	self
		should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
		withExceptionDo: [ :warning |
			self assert: (warning messageText includesSubstring: 'the value the variable a has') ]
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockReadingTempAssignedBeforeItExpectExtracted [

	| transformation |
	transformation := self 
extractSource: '[ :e | e + a ]' 
fromSource: 'm 
		| a |
		a := instVar.
		^ instVar2 collect: [ :e | e + a ]'
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: a 
					^ [ :e | e + a ]').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				a := instVar.
				^ instVar2 collect: (self extractedMethod: a)')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockReadingTempAssignedInEarlierConditionalExpectExtracted [

	| transformation |
	transformation := self 
extractSource: '[ :e | e + a ]' 
fromSource: 'm 
		| a |
		a := 1.
		instVar ifTrue: [ a := 2 ].
		^ instVar2 collect: [ :e | e + a ]'
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: a 
					^ [ :e | e + a ]').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				a := 1.
				instVar ifTrue: [ a := 2 ].
				^ instVar2 collect: (self extractedMethod: a)')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockReadingTempAssignedInEarlierLoopExpectExtracted [

	| transformation |
	transformation := self 
extractSource: '[ a ]' 
fromSource: 'm 
		| a |
		1 to: 3 do: [ :i | a := i ].
		^ [ a ]'
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: a 
					^ [ a ]').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				1 to: 3 do: [ :i | a := i ].
				^ self extractedMethod: a')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractBlockReadingTempAssignedInSameLoopExpectWarning [

	| transformation |
	transformation := self 
extractSource: '[ a ]' 
fromSource: 'm 
		| a blocks |
		blocks := OrderedCollection new.
		1 to: 3 do: [ :i |
			a := i.
			blocks add: [ a ] ].
		^ blocks'
withNewSelector: #extractedMethod:.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractClass [

	| transformation |
	transformation := self 
extractSource: 'Point' 
fromSource: 'm: arg
		| a |
		a := Point new.
		^ a'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					
					^ Point').
		
	self 
		assert: (class parseTreeForSelector: #m:)
		equals: (self parseMethod: 'm: arg
				| a |
				a := self extractedMethod new.
				^ a')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractClassFromAssignmentExpectExtracted [

	| transformation |
	transformation := self 
extractSource: 'ReClassForTesting' 
fromSource: 'm 
		| temp |
		temp := ReClassForTesting'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^ ReClassForTesting').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| temp | 
				temp := self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractClassFromMessageExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'OCParser' 
fromSource: 'm
		instVar := OCParser parseMethod: foo'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^OCParser').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				instVar := self extractedMethod parseMethod: foo')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractFirstOccurrenceOfRepeatedStatementsExpectOnlySelectionReplaced [

	| source transformation |
	source := 'm 
		instVar foo.
		instVar bar.
		instVar baz.
		instVar foo.
		instVar bar'.
	transformation := self 
extractSource: 'instVar foo.
		instVar bar' 
startingAt: (source indexOfSubCollection: 'instVar foo')
fromSource: source
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					instVar foo.
					^ instVar bar').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				self extractedMethod.
				instVar baz.
				instVar foo.
				instVar bar')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractKeywordPartOfMessageExpectFailure [

	| source transformation |
	source := 'm 
		instVar at: 1 put: 2'.
	transformation := self 
extractSource: 'put: 2' 
startingAt: (source indexOfSubCollection: 'put: 2')
fromSource: source
withNewSelector: #extractedMethod.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringError.
	self deny: (class directlyDefinesMethod: #extractedMethod)
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractLiteralExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: '42' 
fromSource: 'm
		instVar := 42'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^ 42').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				instVar := self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractMessageWithBlockAssigningTempUsedOutsideExpectExtracted [

	| transformation |
	transformation := self 
extractSource: 'instVar do: [ :e | a := e ]' 
fromSource: 'm 
		| a |
		instVar do: [ :e | a := e ].
		^ a'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					instVar do: [ :e | a := e ].
					^ a').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				a := self extractedMethod.
				^ a')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractRecursiveBlockExpectWarning [

	| transformation |
	transformation := self 
extractSource: '[ :n | n < 2 ifTrue: [ 1 ] ifFalse: [ n * (fact value: n - 1) ] ]' 
fromSource: 'm 
		| fact |
		fact := [ :n | n < 2 ifTrue: [ 1 ] ifFalse: [ n * (fact value: n - 1) ] ].
		^ fact value: 5'
withNewSelector: #extractedMethod:.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractRepeatedExpressionExpectOnlyFirstOccurrenceReplaced [

	| transformation |
	transformation := self 
extractSource: 'instVar foo' 
fromSource: 'm 
		^ instVar foo + instVar foo'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^ instVar foo').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				^ self extractedMethod + instVar foo')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractSequenceEndingWithReturnExpectExtracted [

	| transformation |
	transformation := self 
extractSource: 'self bar. ^ self end.' 
fromSource: 'm 
		self foo.
		self bar.
		^ self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					self bar. 
					^ self end').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				self foo. 
				^ self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractStatementsEndingWithReturnInBlockExpectExtracted [

	| transformation |
	transformation := self 
extractSource: 'self foo.
		^ x first' 
fromSource: 'm 
		instVar ifNotNil: [ :x |
		self foo.
		^ x first ].
		^ 0'
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: x 
					self foo.
					^ x first').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				instVar ifNotNil: [ :x | ^ self extractedMethod: x ].
				^ 0')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractStatementsWhenEqualStatementFollowsExpectAssignmentReturned [

	| transformation |
	transformation := self 
extractSource: 'a := instVar.
		a foo' 
fromSource: 'm 
		| a |
		a := instVar.
		a foo.
		a foo'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar.
					a foo.
					^ a').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				a := self extractedMethod.
				a foo')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractSuperExpectExtracted [

	| transformation |
	transformation := self 
extractSource: 'super' 
fromSource: 'm 
		^ super someMethod'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^ super').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				^ self extractedMethod someMethod')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractWithUnbalancedParenthesisExpectFailure [

	| source transformation |
	source := 'm ^ (instVar + 2) * 3'.
	transformation := self
		                  extractSource: '(instVar'
		                  startingAt: (source indexOf: $()
		                  fromSource: source
		                  withNewSelector: #extractedMethod.

	self should: [ transformation generateChanges ] raise: RBRefactoringError.
	self deny: (class directlyDefinesMethod: #extractedMethod)
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractedCodeHasMoreThanOneExitPointExpectFailure [

	| transformation |
	transformation := self 
extractSource: 'arg ifOdd: [ ^ false ]. arg ifEven: [ ^ true ].' 
fromSource: 'm: arg
		arg ifOdd: [ ^ false ].
		arg ifEven: [ ^ true ].
		self calculateOn: arg'
withNewSelector: #extractedMethod:.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testExtractedCodeHasTwoExitPointExpectFailure [

	| transformation |
	transformation := self 
extractSource: 'arg ifOdd: [ ^ false ]' 
fromSource: 'm: arg
		arg ifOdd: [ ^ false ].
		self calculateOn: arg'
withNewSelector: #extractedMethod:.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringWarning
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testInstanceVariableIsAssignedInExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'instVar := instVar + 1' 
fromSource: 'm
		instVar := instVar + 1'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					^ instVar := instVar + 1').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testInstanceVariableIsUsedInExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := instVar + 1' 
fromSource: 'm
		| a |
		a := instVar + 1.
		^ a'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar + 1.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				| a |
				a := self extractedMethod.
				^ a')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testMiddleExpressionsOfASequenceGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'self bar.' 
fromSource: 'm 
		self foo.
		self bar.
		self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod ^ self bar.').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm self foo. self extractedMethod. self end')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testMultipleInstanceVariableAssignmentsInExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'instVar := instVar + 1. instVar2 := instVar2 + instVar' 
fromSource: 'm
		instVar := instVar + 1.
		instVar2 := instVar2 + instVar'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					instVar := instVar + 1.
					^ instVar2 := instVar2 + instVar').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testMultipleTempAssignmentWithOneReferencedAfterExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := 2. b := self foo: 8.' 
fromSource: 'm 
		| a b |
		a := 2.
		b := self foo: 8.
		^ a'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a b |
					a := 2. 
					b := self foo: 8.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				| a |
				a := self extractedMethod.
				^ a')
]

{ #category : 'tests - failures' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testMultipleTempAssignmentWithReferencesAfterExtractedCodeExpectFailure [

	| transformation |
	transformation := self 
extractSource: 'a := 2. b := self foo: 8.' 
fromSource: 'm 
		| a b |
		a := 2.
		b := self foo: 8.
		^ a + b'
withNewSelector: #extractedMethod.

	self should: [ transformation generateChanges ]
		raise: RBRefactoringError
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testMultipleTempAssignmentWithoutReferencesAfterExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := 2. b := self foo: 8.' 
fromSource: 'm 
		| a b |
		a := 2.
		b := self foo: 8.
		self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a b |
					a := 2. 
					^ b := self foo: 8').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				self extractedMethod.
				self end')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempAssignmentAndReferenceAfterExtractedCodeExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := 2. self foo: a.' 
fromSource: 'm 
		| a |
		a := 2.
		self foo: a.
		self end: a'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := 2. 
					self foo: a.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				| a |
				a := self extractedMethod.
				self end: a')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempAssignmentAndReferenceExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := 2. self foo: a' 
fromSource: 'm 
		| a |
		a := 2.
		self foo: a'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := 2. 
					^ self foo: a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempAssignmentAndReturnWithTempReferenceExpectGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'a := 2. ^ self foo: a.' 
fromSource: 'm 
		| a |
		a := 2.
		^ self foo: a'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := 2. 
					^ self foo: a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				^ self extractedMethod')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempDeclarationSelectedByIntervalExpectDeclarationKept [

	| source transformation |
	source := 'm
		| a b |
		a := instVar + 1.
		b := a + 1.
		^ b'.
	transformation := self 
extractSource: '| a b |
		a := instVar + 1' 
startingAt: (source indexOf: $|)
fromSource: source
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar + 1.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				| a b |
				a := self extractedMethod.
				b := a + 1.
				^ b')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempDeclarationSelectedWithTempUsedAfterSelectionExpectDeclarationKept [

	| transformation |
	transformation := self 
extractSource: '| a b |
		a := instVar + 1' 
fromSource: 'm
		| a b |
		a := instVar + 1.
		b := a + 1.
		^ b'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar + 1.
					^ a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				| a b |
				a := self extractedMethod.
				b := a + 1.
				^ b')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempDeclarationSelectedWithTempUsedOnlyInSelectionExpectTempDeclaredInExtractedMethod [

	| transformation |
	transformation := self 
extractSource: '| a |
		a := instVar + 1.
		instVar2 := a' 
fromSource: 'm
		| a |
		a := instVar + 1.
		instVar2 := a.
		^ instVar2'
withNewSelector: #extractedMethod.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					| a |
					a := instVar + 1.
					^ instVar2 := a').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm
				self extractedMethod.
				^ instVar2')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTempReadWhenTempIsAlsoAssignedExpectOnlySelectionReplaced [

	| source transformation |
	source := 'm 
		| a |
		a := instVar.
		^ a + 1'.
	transformation := self 
extractSource: 'a' 
startingAt: (source indexOfSubCollection: 'a + 1')
fromSource: source
withNewSelector: #extractedMethod:.

	transformation generateChanges.

	self 
		assert: (class parseTreeForSelector: #extractedMethod:)
		equals: (self parseMethod: 'extractedMethod: a 
					^ a').

	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				| a |
				a := instVar.
				^ (self extractedMethod: a) + 1')
]

{ #category : 'tests' }
ReSemanticsOfCompositeExtractMethodRefactoringTest >> testTwoLastExpressionsOfASequenceGotExtracted [

	| transformation |
	transformation := self 
extractSource: 'self bar. self end.' 
fromSource: 'm 
		self foo.
		self bar.
		self end'
withNewSelector: #extractedMethod.
	transformation generateChanges.
	
self 
		assert: (class parseTreeForSelector: #extractedMethod)
		equals: (self parseMethod: 'extractedMethod 
					self bar. 
					^ self end').
		
	self 
		assert: (class parseTreeForSelector: #m)
		equals: (self parseMethod: 'm 
				self foo. 
				self extractedMethod')
]
