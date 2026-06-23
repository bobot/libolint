  $ cat - > test.smt2 <<EOF
  >   (set-logic FAB)
  >      (assert (=
  >          0 
  >    1))
  > (assert (forall ((x Int)
  >      (y Int)) (= x 
  >            (+ y 1))))
  > (check-sat)
  > EOF

  $ ./smtlib.exe test.smt2 test_out.smt2
  ( 1, 2 --  1,17): set-logic: FAB
  ( 2, 5 --  4, 6): antecedent: (= 0 1)
  ( 2,13 --  4, 5): (= 0 1)
  ( 2,14 --  2,15): =
  ( 3, 9 --  3,10): 0
  ( 4, 3 --  4, 4): 1
  ( 5, 0 --  7,21): antecedent: (∀ (x : Int) (y : Int) . (= x (+ y 1)))
  ( 5, 8 --  7,20): (∀ (x : Int) (y : Int) . (= x (+ y 1)))
  ( 5,17 --  5,24): (x : Int)
  ( 5,18 --  5,19): x
  ( 5,20 --  5,23): Int
  ( 6, 5 --  6,12): (y : Int)
  ( 6, 6 --  6, 7): y
  ( 6, 8 --  6,11): Int
  ( 6,14 --  7,19): (= x (+ y 1))
  ( 6,15 --  6,16): =
  ( 6,17 --  6,18): x
  ( 7,11 --  7,18): (+ y 1)
  ( 7,12 --  7,13): +
  ( 7,14 --  7,15): y
  ( 7,16 --  7,17): 1
  ( 8, 0 --  8,11): prove

  $ cat test_out.smt2
  (set-logic FAB)
  (assert (=
           0 
           1))
  (assert (forall ((x Int)
                   (y Int)) (= x 
                             (+ y 1))))
  (check-sat)


