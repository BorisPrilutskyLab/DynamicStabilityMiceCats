function f = DerivativeBP(p,frq,L)
f = p; %pre-allocation for speed
for i = 3:L-2
    f(i) = .1*frq*(-2*p(i-2) - p(i-1) + p(i+1) + 2*p(i+2));
end
f(1) = .05*frq*(-21*p(1) + 13*p(2) + 17*p(3) - 9*p(4));
f(2) = .05*frq*(-11*p(1) + 3*p(2) + 7*p(3) + p(4));

f(L) = -.05*frq*(-21*p(L) + 13*p(L-1) + 17*p(L-2) - 9*p(L-3));
f(L-1) = -.05*frq*(-11*p(L) + 3*p(L-1) + 7*p(L-2) + p(L-3));
end