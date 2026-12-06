import type { AIProvider, AIProviderType, ModelDefinition, ModelOption } from '@/types';
import { OpenAIProvider } from './openai';
import { OpenRouterProvider } from './openrouter';
import { OllamaProvider } from './ollama';

// ─── Model Registry ────────────────────────────────────────────
// Supports free local Ollama (MacBook Pro 64GB / Mac mini), ultra-cheap
// OpenRouter models (DeepSeek V4 Flash/Pro, Gemma free), and OpenAI.

export const MODEL_REGISTRY: ModelDefinition[] = [
  {
    id: 'ollama-qwen3.5',
    name: 'Qwen 3 (Local Ollama)',
    provider: 'ollama',
    modelId: process.env.OLLAMA_MODEL || 'qwen3:32b',
    costInput: 0,
    costOutput: 0,
    contextWindow: 128000,
    free: true,
  },
  {
    id: 'deepseek-v4-flash',
    name: 'DeepSeek V4 Flash',
    provider: 'openrouter',
    modelId: 'deepseek/deepseek-v4-flash',
    costInput: 0.077,
    costOutput: 0.154,
    contextWindow: 1048576,
    free: false,
  },
  {
    id: 'gemma-4-26b-free',
    name: 'Gemma 4 26B (Free)',
    provider: 'openrouter',
    modelId: 'google/gemma-4-26b-a4b-it:free',
    costInput: 0,
    costOutput: 0,
    contextWindow: 262144,
    free: true,
  },
  {
    id: 'deepseek-v4-pro',
    name: 'DeepSeek V4 Pro',
    provider: 'openrouter',
    modelId: 'deepseek/deepseek-v4-pro',
    costInput: 0.435,
    costOutput: 0.87,
    contextWindow: 1048576,
    free: false,
  },
  {
    id: 'gpt-4o-mini',
    name: 'GPT-4o Mini',
    provider: 'openai',
    modelId: 'gpt-4o-mini',
    costInput: 0.15,
    costOutput: 0.6,
    contextWindow: 128000,
    free: false,
  },
];

function providerConfigured(provider: AIProviderType): boolean {
  if (provider === 'ollama') return process.env.OLLAMA_ENABLED === 'true';
  if (provider === 'openrouter') return !!process.env.OPENROUTER_KEY;
  return !!process.env.OPENAI_API_KEY;
}

export function getSelectableModels(): ModelOption[] {
  return MODEL_REGISTRY.filter((m) => providerConfigured(m.provider)).map((m) => ({
    id: m.id,
    name: m.name,
    provider: m.provider,
    free: m.free,
  }));
}

export function getModelById(id: string): ModelDefinition | undefined {
  return MODEL_REGISTRY.find((m) => m.id === id);
}

export function getDefaultModelId(): string {
  if (process.env.OLLAMA_ENABLED === 'true') return 'ollama-qwen3.5';
  if (process.env.OPENROUTER_KEY) return 'deepseek-v4-flash';
  return 'gpt-4o-mini';
}

/**
 * Runtime fallback chain, in order of reliability & cost:
 * Local Ollama (if enabled) → DeepSeek V4 Flash (pennies, reliable) →
 * Gemma 4 Free → GPT-4o Mini.
 */
export function getFallbackModelIds(): string[] {
  const chain: string[] = [];
  if (process.env.OLLAMA_ENABLED === 'true') chain.push('ollama-qwen3.5');
  if (process.env.OPENROUTER_KEY) {
    chain.push('deepseek-v4-flash');
    chain.push('gemma-4-26b-free');
  }
  if (process.env.OPENAI_API_KEY) chain.push('gpt-4o-mini');
  if (chain.length === 0) chain.push('gpt-4o-mini');
  return chain;
}

// ─── Provider Instances ────────────────────────────────────────

const instances: Partial<Record<AIProviderType, AIProvider>> = {};

function getProviderInstance(provider: AIProviderType): AIProvider {
  let instance = instances[provider];
  if (!instance) {
    if (provider === 'ollama') instance = new OllamaProvider();
    else if (provider === 'openrouter') instance = new OpenRouterProvider();
    else instance = new OpenAIProvider();
    instances[provider] = instance;
  }
  return instance;
}

export function getAIProvider(modelId?: string): AIProvider {
  const model = getModelById(modelId || getDefaultModelId()) ?? getModelById('gpt-4o-mini')!;
  const provider = getProviderInstance(model.provider);
  provider.setActiveModel(model.modelId);
  return provider;
}
