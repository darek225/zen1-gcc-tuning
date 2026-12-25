0000000000005bf0 <fma_red>:
    5bf0:	f3 0f 1e fa          	endbr64
    5bf4:	48 89 f9             	mov    %rdi,%rcx
    5bf7:	85 f6                	test   %esi,%esi
    5bf9:	0f 8e 91 00 00 00    	jle    5c90 <fma_red+0xa0>
    5bff:	8d 46 ff             	lea    -0x1(%rsi),%eax
    5c02:	83 f8 02             	cmp    $0x2,%eax
    5c05:	0f 86 96 00 00 00    	jbe    5ca1 <fma_red+0xb1>
    5c0b:	89 f2                	mov    %esi,%edx
    5c0d:	48 89 f8             	mov    %rdi,%rax
    5c10:	c5 f0 57 c9          	vxorps %xmm1,%xmm1,%xmm1
    5c14:	c1 ea 02             	shr    $0x2,%edx
    5c17:	48 c1 e2 04          	shl    $0x4,%rdx
    5c1b:	48 01 fa             	add    %rdi,%rdx
    5c1e:	66 90                	xchg   %ax,%ax
    5c20:	c5 f8 10 10          	vmovups (%rax),%xmm2
    5c24:	48 83 c0 10          	add    $0x10,%rax
    5c28:	c5 e8 59 c2          	vmulps %xmm2,%xmm2,%xmm0
    5c2c:	c5 f0 58 c8          	vaddps %xmm0,%xmm1,%xmm1
    5c30:	48 39 c2             	cmp    %rax,%rdx
    5c33:	75 eb                	jne    5c20 <fma_red+0x30>
    5c35:	c5 f0 12 c1          	vmovhlps %xmm1,%xmm1,%xmm0
    5c39:	89 f0                	mov    %esi,%eax
    5c3b:	c5 f8 58 c9          	vaddps %xmm1,%xmm0,%xmm1
    5c3f:	83 e0 fc             	and    $0xfffffffc,%eax
    5c42:	c5 f0 c6 c1 55       	vshufps $0x55,%xmm1,%xmm1,%xmm0
    5c47:	c5 f8 58 c1          	vaddps %xmm1,%xmm0,%xmm0
    5c4b:	40 f6 c6 03          	test   $0x3,%sil
    5c4f:	74 4f                	je     5ca0 <fma_red+0xb0>
    5c51:	48 63 d0             	movslq %eax,%rdx
    5c54:	8d 78 01             	lea    0x1(%rax),%edi
    5c57:	48 c1 e2 02          	shl    $0x2,%rdx
    5c5b:	c5 fa 10 0c 11       	vmovss (%rcx,%rdx,1),%xmm1
    5c60:	c4 e2 71 b9 c1       	vfmadd231ss %xmm1,%xmm1,%xmm0
    5c65:	39 fe                	cmp    %edi,%esi
    5c67:	7e 2b                	jle    5c94 <fma_red+0xa4>
    5c69:	c5 fa 10 4c 11 04    	vmovss 0x4(%rcx,%rdx,1),%xmm1
    5c6f:	83 c0 02             	add    $0x2,%eax
    5c72:	c4 e2 71 b9 c1       	vfmadd231ss %xmm1,%xmm1,%xmm0
    5c77:	39 c6                	cmp    %eax,%esi
    5c79:	7e 19                	jle    5c94 <fma_red+0xa4>
    5c7b:	c5 fa 10 4c 11 08    	vmovss 0x8(%rcx,%rdx,1),%xmm1
    5c81:	c4 e2 71 b9 c1       	vfmadd231ss %xmm1,%xmm1,%xmm0
    5c86:	c3                   	ret
    5c87:	66 0f 1f 84 00 00 00 	nopw   0x0(%rax,%rax,1)
    5c8e:	00 00 
    5c90:	c5 f8 57 c0          	vxorps %xmm0,%xmm0,%xmm0
    5c94:	c3                   	ret
    5c95:	66 66 2e 0f 1f 84 00 	data16 cs nopw 0x0(%rax,%rax,1)
    5c9c:	00 00 00 00 
    5ca0:	c3                   	ret
    5ca1:	31 c0                	xor    %eax,%eax
    5ca3:	c5 f8 57 c0          	vxorps %xmm0,%xmm0,%xmm0
    5ca7:	eb a8                	jmp    5c51 <fma_red+0x61>
    5ca9:	0f 1f 80 00 00 00 00 	nopl   0x0(%rax)

0000000000005cb0 <fma_red4>:
    5cb0:	f3 0f 1e fa          	endbr64
    5cb4:	85 f6                	test   %esi,%esi
    5cb6:	7e 48                	jle    5d00 <fma_red4+0x50>
    5cb8:	ff ce                	dec    %esi
