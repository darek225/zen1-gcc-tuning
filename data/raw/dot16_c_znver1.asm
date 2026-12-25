0000000000005220 <dot16_c>:
    5220:	f3 0f 1e fa          	endbr64
    5224:	48 89 f9             	mov    %rdi,%rcx
    5227:	85 d2                	test   %edx,%edx
    5229:	0f 8e 31 01 00 00    	jle    5360 <dot16_c+0x140>
    522f:	8d 42 ff             	lea    -0x1(%rdx),%eax
    5232:	83 f8 06             	cmp    $0x6,%eax
    5235:	0f 86 36 01 00 00    	jbe    5371 <dot16_c+0x151>
    523b:	89 d7                	mov    %edx,%edi
    523d:	31 c0                	xor    %eax,%eax
    523f:	c5 f1 ef c9          	vpxor  %xmm1,%xmm1,%xmm1
    5243:	c1 ef 03             	shr    $0x3,%edi
    5246:	48 c1 e7 04          	shl    $0x4,%rdi
    524a:	66 0f 1f 44 00 00    	nopw   0x0(%rax,%rax,1)
    5250:	c5 fa 6f 14 01       	vmovdqu (%rcx,%rax,1),%xmm2
    5255:	c5 e9 f5 04 06       	vpmaddwd (%rsi,%rax,1),%xmm2,%xmm0
    525a:	48 83 c0 10          	add    $0x10,%rax
    525e:	c5 f1 fe c8          	vpaddd %xmm0,%xmm1,%xmm1
    5262:	48 39 c7             	cmp    %rax,%rdi
    5265:	75 e9                	jne    5250 <dot16_c+0x30>
    5267:	c5 f9 73 d9 08       	vpsrldq $0x8,%xmm1,%xmm0
    526c:	c5 f1 fe c8          	vpaddd %xmm0,%xmm1,%xmm1
    5270:	41 89 d0             	mov    %edx,%r8d
    5273:	c5 f9 73 d9 04       	vpsrldq $0x4,%xmm1,%xmm0
    5278:	c5 f1 fe c8          	vpaddd %xmm0,%xmm1,%xmm1
    527c:	41 83 e0 f8          	and    $0xfffffff8,%r8d
    5280:	c5 f9 7e c8          	vmovd  %xmm1,%eax
    5284:	f6 c2 07             	test   $0x7,%dl
    5287:	0f 84 e3 00 00 00    	je     5370 <dot16_c+0x150>
    528d:	4d 63 d0             	movslq %r8d,%r10
    5290:	46 0f bf 0c 51       	movswl (%rcx,%r10,2),%r9d
    5295:	4b 8d 3c 12          	lea    (%r10,%r10,1),%rdi
    5299:	46 0f bf 14 56       	movswl (%rsi,%r10,2),%r10d
    529e:	45 0f af ca          	imul   %r10d,%r9d
    52a2:	44 01 c8             	add    %r9d,%eax
    52a5:	45 8d 48 01          	lea    0x1(%r8),%r9d
    52a9:	44 39 ca             	cmp    %r9d,%edx
    52ac:	0f 8e b0 00 00 00    	jle    5362 <dot16_c+0x142>
    52b2:	44 0f bf 4c 39 02    	movswl 0x2(%rcx,%rdi,1),%r9d
    52b8:	44 0f bf 54 3e 02    	movswl 0x2(%rsi,%rdi,1),%r10d
    52be:	45 0f af ca          	imul   %r10d,%r9d
