! 100Calc Fortran engine: reads "a op b", prints the result or ERR.
program calc
  use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
  implicit none
  character(len=256) :: line
  character(len=64) :: tok(4)
  real(8) :: a, b, r
  integer :: ios, n, i
  read(*, '(A)', iostat=ios) line; if (ios /= 0) call fail()
  call split()
  if (n /= 3) call fail()
  do i = 1, 3, 2
     if (verify(trim(tok(i)), '0123456789.+-') /= 0 .or. scan(trim(tok(i)), '+-', back=.true.) > 1) call fail()
  end do
  read(tok(1), *, iostat=ios) a; if (ios /= 0) call fail()
  read(tok(3), *, iostat=ios) b
  if (ios /= 0 .or. .not. ieee_is_finite(a) .or. .not. ieee_is_finite(b)) call fail()
  select case (trim(tok(2)))
  case ('+'); r = a + b
  case ('-'); r = a - b
  case ('*'); r = a * b
  case ('/'); if (b == 0.0d0) call fail(); r = a / b
  case ('^'); if (a < 0.0d0 .and. b /= aint(b)) call fail(); if (a == 0.0d0 .and. b < 0.0d0) call fail(); r = a ** b
  case default; call fail()
  end select
  if (.not. ieee_is_finite(r)) call fail()
  print '(g0)', r
contains
  subroutine fail(); print '(A)', 'ERR'; stop; end subroutine fail
  subroutine split(); character(len=3), parameter :: ws = ' ' // achar(9) // achar(13)
     integer :: j, k
     tok = ''; n = 0; i = 1
     do while (i <= len_trim(line))
        j = verify(line(i:), ws); if (j == 0) exit
        i = i + j - 1; k = scan(line(i:), ws)
        if (k == 0) then; k = len_trim(line) + 1; else; k = i + k - 1; end if
        if (n >= 4) then; n = 5; return; end if
        n = n + 1; tok(n) = line(i:k-1); i = k
     end do
  end subroutine split
end program calc
