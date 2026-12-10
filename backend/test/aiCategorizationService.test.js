const test = require('node:test');
const assert = require('node:assert/strict');
const {
    categorizeComplaint,
    getRuleSuggestions
} = require('../services/aiCategorizationService');

test('marks sunog and aksidente reports as high-priority public safety', () => {
    assert.deepEqual(getRuleSuggestions('May sunog sa kabilang purok.'), {
        suggestedCategory: 'Public safety',
        suggestedPriority: 'High'
    });
    assert.deepEqual(getRuleSuggestions('May aksidente sa kalsada.'), {
        suggestedCategory: 'Public safety',
        suggestedPriority: 'High'
    });
});

test('categorizes basura as waste management without raising priority', () => {
    assert.deepEqual(getRuleSuggestions('May basura sa kanto.'), {
        suggestedCategory: 'Waste management',
        suggestedPriority: null
    });
});

test('leaves unrecognized text for the configured fallback', () => {
    assert.deepEqual(getRuleSuggestions('Please inspect the community hall.'), {
        suggestedCategory: null,
        suggestedPriority: null
    });
});

test('uses the normal fallback when the AI key is not configured', async (t) => {
    const previousKey = process.env.GEMINI_API_KEY;
    delete process.env.GEMINI_API_KEY;
    t.after(() => {
        if (previousKey === undefined) {
            delete process.env.GEMINI_API_KEY;
        } else {
            process.env.GEMINI_API_KEY = previousKey;
        }
    });

    assert.deepEqual(await categorizeComplaint('Concern', 'Please inspect the hall.'), {
        suggested_category: 'General/Uncategorized',
        suggested_priority: 'Low'
    });
});

test('keeps emergency rules when the AI request fails', async (t) => {
    const previousKey = process.env.GEMINI_API_KEY;
    const previousFetch = global.fetch;
    const previousConsoleError = console.error;
    process.env.GEMINI_API_KEY = 'test-key';
    global.fetch = async () => {
        throw new TypeError('network unavailable');
    };
    console.error = () => {};
    t.after(() => {
        if (previousKey === undefined) {
            delete process.env.GEMINI_API_KEY;
        } else {
            process.env.GEMINI_API_KEY = previousKey;
        }
        global.fetch = previousFetch;
        console.error = previousConsoleError;
    });

    assert.deepEqual(await categorizeComplaint('Emergency', 'May sunog sa kanto.'), {
        suggested_category: 'Public safety',
        suggested_priority: 'High'
    });
});
