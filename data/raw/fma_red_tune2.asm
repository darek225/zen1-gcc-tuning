0000000000005760 <fma_red>:
    5760:	f3 0f 1e fa          	endbr64
    5764:	89 f1                	mov    %esi,%ecx
    5766:	85 f6                	test   %esi,%esi
    5768:	0f 8e e2 00 00 00    	jle    5850 <fma_red+0xf0>
    576e:	8d 46 ff             	lea    -0x1(%rsi),%eax
    5771:	83 f8 06             	cmp    $0x6,%eax
    5774:	0f 86 ea 00 00 00    	jbe    5864 <fma_red+0x104>
    577a:	89 f2                	mov    %esi,%edx
    577c:	48 89 f8             	mov    %rdi,%rax
    577f:	c5 f0 57 c9          	vxorps %xmm1,%xmm1,%xmm1
    5783:	c1 ea 03             	shr    $0x3,%edx
    5786:	48 c1 e2 05          	shl    $0x5,%rdx
    578a:	48 01 fa             	add    %rdi,%rdx
    578d:	0f 1f 00             	nopl   (%rax)
    5790:	c5 fc 10 20          	vmovups (%rax),%ymm4
    5794:	48 83 c0 20          	add    $0x20,%rax
    5798:	c5 dc 59 c4          	vmulps %ymm4,%ymm4,%ymm0
    579c:	c5 f4 58 c8          	vaddps %ymm0,%ymm1,%ymm1
    57a0:	48 39 c2             	cmp    %rax,%rdx
    57a3:	75 eb                	jne    5790 <fma_red+0x30>
    57a5:	c4 e3 7d 19 cb 01    	vextractf128 $0x1,%ymm1,%xmm3
    57ab:	89 c8                	mov    %ecx,%eax
    57ad:	c5 e0 58 c1          	vaddps %xmm1,%xmm3,%xmm0
    57b1:	83 e0 f8             	and    $0xfffffff8,%eax
    57b4:	c5 f0 58 cb          	vaddps %xmm3,%xmm1,%xmm1
    57b8:	89 c2                	mov    %eax,%edx
    57ba:	c5 f8 12 d0          	vmovhlps %xmm0,%xmm0,%xmm2
    57be:	c5 e8 58 d0          	vaddps %xmm0,%xmm2,%xmm2
    57c2:	c5 e8 c6 c2 55       	vshufps $0x55,%xmm2,%xmm2,%xmm0
    57c7:	c5 f8 58 c2          	vaddps %xmm2,%xmm0,%xmm0
    57cb:	39 c1                	cmp    %eax,%ecx
    57cd:	0f 84 8d 00 00 00    	je     5860 <fma_red+0x100>
    57d3:	c5 f8 77             	vzeroupper
    57d6:	89 ce                	mov    %ecx,%esi
    57d8:	29 d6                	sub    %edx,%esi
    57da:	44 8d 46 ff          	lea    -0x1(%rsi),%r8d
    57de:	41 83 f8 02          	cmp    $0x2,%r8d
    57e2:	76 27                	jbe    580b <fma_red+0xab>
    57e4:	c5 f8 10 04 97       	vmovups (%rdi,%rdx,4),%xmm0
    57e9:	89 f2                	mov    %esi,%edx
    57eb:	83 e2 fc             	and    $0xfffffffc,%edx
    57ee:	01 d0                	add    %edx,%eax
    57f0:	83 e6 03             	and    $0x3,%esi
    57f3:	c4 e2 71 98 c0       	vfmadd132ps %xmm0,%xmm1,%xmm0
    57f8:	c5 f8 12 c8          	vmovhlps %xmm0,%xmm0,%xmm1
    57fc:	c5 f0 58 c8          	vaddps %xmm0,%xmm1,%xmm1
    5800:	c5 f0 c6 c1 55       	vshufps $0x55,%xmm1,%xmm1,%xmm0
    5805:	c5 f8 58 c1          	vaddps %xmm1,%xmm0,%xmm0
    5809:	74 49                	je     5854 <fma_red+0xf4>
    580b:	48 63 d0             	movslq %eax,%rdx
    580e:	8d 70 01             	lea    0x1(%rax),%esi
    5811:	48 c1 e2 02          	shl    $0x2,%rdx
    5815:	c5 fa 10 0c 17       	vmovss (%rdi,%rdx,1),%xmm1
    581a:	c4 e2 71 b9 c1       	vfmadd231ss %xmm1,%xmm1,%xmm0
    581f:	39 f1                	cmp    %esi,%ecx
    5821:	7e 31                	jle    5854 <fma_red+0xf4>
    5823:	c5 fa 10 4c 17 04    	vmovss 0x4(%rdi,%rdx,1),%xmm1
    5829:	83 c0 02             	add    $0x2,%eax
    582c:	c4 e2 71 b9 c1       	vfmadd231ss %xmm1,%xmm1,%xmm0
    5831:	39 c1                	cmp    %eax,%ecx
