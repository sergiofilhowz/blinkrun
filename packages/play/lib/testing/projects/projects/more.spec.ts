import { test } from '@playwright/test'; test('first of more', ({}, info) => { console.log(info.repeatEachIndex, info.outputDir.split('/').slice(-2).join('/')); });
