0000000000005380 <dot8_c>:
    5380:	f3 0f 1e fa          	endbr64
    5384:	48 89 f1             	mov    %rsi,%rcx
    5387:	89 d6                	mov    %edx,%esi
    5389:	85 d2                	test   %edx,%edx
    538b:	0f 8e 2f 02 00 00    	jle    55c0 <dot8_c+0x240>
    5391:	8d 42 ff             	lea    -0x1(%rdx),%eax
    5394:	83 f8 0e             	cmp    $0xe,%eax
    5397:	0f 86 26 02 00 00    	jbe    55c3 <dot8_c+0x243>
    539d:	c1 ea 04             	shr    $0x4,%edx
    53a0:	31 c0                	xor    %eax,%eax
    53a2:	c5 e9 ef d2          	vpxor  %xmm2,%xmm2,%xmm2
    53a6:	48 c1 e2 04          	shl    $0x4,%rdx
    53aa:	66 0f 1f 44 00 00    	nopw   0x0(%rax,%rax,1)
    53b0:	c5 fa 6f 04 07       	vmovdqu (%rdi,%rax,1),%xmm0
    53b5:	c5 fa 6f 1c 01       	vmovdqu (%rcx,%rax,1),%xmm3
    53ba:	48 83 c0 10          	add    $0x10,%rax
    53be:	c4 e2 79 30 c8       	vpmovzxbw %xmm0,%xmm1
    53c3:	c4 e2 79 20 e3       	vpmovsxbw %xmm3,%xmm4
    53c8:	c5 f9 73 d8 08       	vpsrldq $0x8,%xmm0,%xmm0
    53cd:	c5 e1 73 db 08       	vpsrldq $0x8,%xmm3,%xmm3
    53d2:	c5 f1 d5 cc          	vpmullw %xmm4,%xmm1,%xmm1
    53d6:	c4 e2 79 20 db       	vpmovsxbw %xmm3,%xmm3
    53db:	c4 e2 79 30 c0       	vpmovzxbw %xmm0,%xmm0
    53e0:	c5 f9 d5 c3          	vpmullw %xmm3,%xmm0,%xmm0
    53e4:	c4 e2 79 23 d9       	vpmovsxwd %xmm1,%xmm3
    53e9:	c5 f1 73 d9 08       	vpsrldq $0x8,%xmm1,%xmm1
    53ee:	c4 e2 79 23 c9       	vpmovsxwd %xmm1,%xmm1
    53f3:	c5 e1 fe d2          	vpaddd %xmm2,%xmm3,%xmm2
    53f7:	c5 f1 fe ca          	vpaddd %xmm2,%xmm1,%xmm1
    53fb:	c4 e2 79 23 d0       	vpmovsxwd %xmm0,%xmm2
    5400:	c5 f9 73 d8 08       	vpsrldq $0x8,%xmm0,%xmm0
    5405:	c4 e2 79 23 c0       	vpmovsxwd %xmm0,%xmm0
    540a:	c5 e9 fe d1          	vpaddd %xmm1,%xmm2,%xmm2
    540e:	c5 f9 fe d2          	vpaddd %xmm2,%xmm0,%xmm2
    5412:	48 39 d0             	cmp    %rdx,%rax
    5415:	75 99                	jne    53b0 <dot8_c+0x30>
    5417:	c5 f9 73 da 08       	vpsrldq $0x8,%xmm2,%xmm0
    541c:	89 f2                	mov    %esi,%edx
    541e:	c5 e9 fe c0          	vpaddd %xmm0,%xmm2,%xmm0
    5422:	c5 f9 6f da          	vmovdqa %xmm2,%xmm3
