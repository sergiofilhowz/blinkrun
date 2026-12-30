import { test } from '@playwright/test';
test('first', () => { console.log('first', process.env.FROM_SETUP); });
test('second', ({}, info) => { console.log('second', info.project.name, info.project.dependencies); });
test('second not', () => {});
test('third', () => {});
